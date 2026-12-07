// Pruebas de firestore.rules contra el emulador.
// Ejecutar desde la raíz:  npm --prefix pruebas_reglas test
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';

import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { doc, GeoPoint, getDoc, setDoc, updateDoc, deleteDoc, collection, addDoc, serverTimestamp, Timestamp } from 'firebase/firestore';

let entorno;

const puntoBase = (extra = {}) => ({
  nombre: 'Centro de acopio Villa Fátima',
  categoria: 'centro_acopio',
  ubicacion: new GeoPoint(-16.48, -68.11),
  tiposResiduo: ['plastico', 'papel'],
  direccion: 'Av. Tejada Sorzano',
  fuente: 'usuario',
  estado: 'pendiente',
  creadoPor: 'ana',
  ...extra,
});

before(async () => {
  entorno = await initializeTestEnvironment({
    projectId: 'demo-mi-ciudad-limpia',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'), host: '127.0.0.1', port: 8080 },
  });
});

after(async () => entorno.cleanup());

beforeEach(async () => {
  await entorno.clearFirestore();
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'usuarios/admin1'), { nombre: 'Admin', correo: 'a@x.bo', tipo: 'ciudadano', rol: 'admin' });
    await setDoc(doc(db, 'usuarios/ana'), { nombre: 'Ana', correo: 'ana@x.bo', tipo: 'ciudadano', rol: 'usuario' });
    await setDoc(doc(db, 'puntos_reciclaje/aprobado'), puntoBase({ estado: 'aprobado', fuente: 'gamlp', creadoPor: null }));
    await setDoc(doc(db, 'puntos_reciclaje/pendienteAna'), puntoBase());
    await setDoc(doc(db, 'reportes/r1'), { tipo: 'otro', descripcion: 'x', estado: 'abierto', creadoPor: 'ana', ubicacion: new GeoPoint(-16.5, -68.1) });
  });
});

const visitante = () => entorno.unauthenticatedContext().firestore();
const como = (uid) => entorno.authenticatedContext(uid).firestore();

describe('puntos de reciclaje', () => {
  test('un visitante ve los puntos aprobados', async () => {
    await assertSucceeds(getDoc(doc(visitante(), 'puntos_reciclaje/aprobado')));
  });

  test('un visitante no ve puntos pendientes', async () => {
    await assertFails(getDoc(doc(visitante(), 'puntos_reciclaje/pendienteAna')));
  });

  test('el autor ve su punto pendiente y otro usuario no', async () => {
    await assertSucceeds(getDoc(doc(como('ana'), 'puntos_reciclaje/pendienteAna')));
    await assertFails(getDoc(doc(como('beto'), 'puntos_reciclaje/pendienteAna')));
  });

  test('un visitante no puede registrar puntos', async () => {
    await assertFails(addDoc(collection(visitante(), 'puntos_reciclaje'), puntoBase({ creadoPor: null })));
  });

  test('un usuario registra un punto pendiente a su nombre', async () => {
    await assertSucceeds(addDoc(collection(como('ana'), 'puntos_reciclaje'), puntoBase()));
  });

  test('un usuario no puede publicar un punto ya aprobado', async () => {
    await assertFails(addDoc(collection(como('ana'), 'puntos_reciclaje'), puntoBase({ estado: 'aprobado' })));
  });

  test('un usuario no puede registrar a nombre de otro', async () => {
    await assertFails(addDoc(collection(como('ana'), 'puntos_reciclaje'), puntoBase({ creadoPor: 'beto' })));
  });

  test('un punto sin materiales o con nombre vacío se rechaza', async () => {
    await assertFails(addDoc(collection(como('ana'), 'puntos_reciclaje'), puntoBase({ tiposResiduo: [] })));
    await assertFails(addDoc(collection(como('ana'), 'puntos_reciclaje'), puntoBase({ nombre: '' })));
  });

  test('el autor edita su punto si sigue pendiente', async () => {
    await assertSucceeds(updateDoc(doc(como('ana'), 'puntos_reciclaje/pendienteAna'), { nombre: 'Acopio Villa Fátima' }));
  });

  test('el autor no puede aprobarse a sí mismo', async () => {
    await assertFails(updateDoc(doc(como('ana'), 'puntos_reciclaje/pendienteAna'), { estado: 'aprobado' }));
  });

  test('otro usuario no edita ni borra puntos ajenos', async () => {
    await assertFails(updateDoc(doc(como('beto'), 'puntos_reciclaje/pendienteAna'), { nombre: 'Otro nombre' }));
    await assertFails(deleteDoc(doc(como('beto'), 'puntos_reciclaje/pendienteAna')));
  });

  test('el administrador aprueba y edita puntos municipales', async () => {
    await assertSucceeds(updateDoc(doc(como('admin1'), 'puntos_reciclaje/pendienteAna'), { estado: 'aprobado' }));
    await assertSucceeds(updateDoc(doc(como('admin1'), 'puntos_reciclaje/aprobado'), { horarioTexto: 'Lunes a sábado' }));
  });
});

describe('usuarios', () => {
  test('al registrarse el usuario se crea con rol usuario', async () => {
    await assertSucceeds(
      setDoc(doc(como('beto'), 'usuarios/beto'), { nombre: 'Beto', correo: 'b@x.bo', tipo: 'ciudadano', rol: 'usuario' }),
    );
  });

  test('nadie se crea como administrador', async () => {
    await assertFails(
      setDoc(doc(como('beto'), 'usuarios/beto'), { nombre: 'Beto', correo: 'b@x.bo', tipo: 'ciudadano', rol: 'admin' }),
    );
  });

  test('el usuario no puede cambiar su propio rol', async () => {
    await assertFails(updateDoc(doc(como('ana'), 'usuarios/ana'), { rol: 'admin' }));
    await assertSucceeds(updateDoc(doc(como('ana'), 'usuarios/ana'), { nombre: 'Ana María' }));
  });

  test('un usuario no lee el perfil de otro', async () => {
    await assertFails(getDoc(doc(como('beto'), 'usuarios/ana')));
  });
});

describe('reportes', () => {
  test('un usuario con sesión reporta un problema', async () => {
    await assertSucceeds(
      addDoc(collection(como('beto'), 'reportes'), {
        tipo: 'contenedor_lleno',
        descripcion: 'Desborda desde ayer',
        estado: 'abierto',
        creadoPor: 'beto',
        ubicacion: new GeoPoint(-16.5, -68.1),
      }),
    );
  });

  test('un visitante no puede reportar', async () => {
    await assertFails(
      addDoc(collection(visitante(), 'reportes'), {
        tipo: 'otro', descripcion: '', estado: 'abierto', creadoPor: null, ubicacion: new GeoPoint(-16.5, -68.1),
      }),
    );
  });

  test('otro usuario no lee reportes ajenos; el admin sí y los resuelve', async () => {
    await assertFails(getDoc(doc(como('beto'), 'reportes/r1')));
    await assertSucceeds(getDoc(doc(como('admin1'), 'reportes/r1')));
    await assertSucceeds(updateDoc(doc(como('admin1'), 'reportes/r1'), { estado: 'resuelto' }));
  });

  test('el autor no puede marcar su reporte como resuelto', async () => {
    await assertFails(updateDoc(doc(como('ana'), 'reportes/r1'), { estado: 'resuelto' }));
  });
});

describe('eliminar cuenta', () => {
  test('el usuario borra su perfil, pero no el de otro', async () => {
    await assertFails(deleteDoc(doc(como('beto'), 'usuarios/ana')));
    await assertSucceeds(deleteDoc(doc(como('ana'), 'usuarios/ana')));
  });

  test('el usuario borra sus reportes, pero no los de otro', async () => {
    await assertFails(deleteDoc(doc(como('beto'), 'reportes/r1')));
    await assertSucceeds(deleteDoc(doc(como('ana'), 'reportes/r1')));
  });

  test('un visitante no borra perfiles', async () => {
    await assertFails(deleteDoc(doc(visitante(), 'usuarios/ana')));
  });
});

// Documentos con la forma exacta que escribe la app (lib/data/firestore_repos.dart,
// lib/estado/sesion.dart): las reglas endurecidas no deben romperlos.
const puntoDeLaApp = (extra = {}) => ({
  nombre: 'Centro de acopio Villa Fátima',
  nombreBusqueda: 'centro de acopio villa fatima',
  categoria: 'centro_acopio',
  ubicacion: new GeoPoint(-16.48, -68.11),
  tiposResiduo: ['plastico', 'papel', 'carton'],
  direccion: null,
  horario: [
    { dias: [1, 2, 3, 4, 5], abre: '08:00', cierra: '12:00' },
    { dias: [1, 2, 3, 4, 5], abre: '14:30', cierra: '18:30' },
  ],
  horarioTexto: null,
  materialesVerificados: true,
  zona: null,
  macrodistrito: null,
  telefono: '71234567',
  fuente: 'usuario',
  estado: 'pendiente',
  motivoRechazo: null,
  creadoPor: 'ana',
  actualizadoEn: serverTimestamp(),
  ...extra,
});

const reporteDeLaApp = (extra = {}) => ({
  tipo: 'contenedor_lleno',
  descripcion: 'Desborda desde ayer',
  ubicacion: new GeoPoint(-16.5, -68.1),
  idPunto: null,
  nombrePunto: 'Basurero 3,2 m³, Sopocachi',
  idContenedor: 12,
  estado: 'abierto',
  creadoPor: 'beto',
  creadoEn: serverTimestamp(),
  ...extra,
});

const nuevoPunto = (datos) => addDoc(collection(como('ana'), 'puntos_reciclaje'), datos);

describe('forma de los datos: lo que escribe la app pasa', () => {
  test('registrar un punto con todos los campos de la app', async () => {
    await assertSucceeds(nuevoPunto(puntoDeLaApp({ creadoEn: serverTimestamp() })));
  });

  test('editar un punto propio como lo hace la app (set con merge)', async () => {
    await assertSucceeds(setDoc(doc(como('ana'), 'puntos_reciclaje/pendienteAna'), puntoDeLaApp(), { merge: true }));
  });

  test('crear el perfil y guardar preferencias como la app', async () => {
    await assertSucceeds(
      setDoc(doc(como('beto'), 'usuarios/beto'), {
        nombre: 'Beto', correo: 'b@x.bo', tipo: 'ciudadano', rol: 'usuario', creadoEn: serverTimestamp(),
      }),
    );
    const preferencias = { tema: 'dark', acento: 'pino', escalaTexto: 1, altoContraste: false, reducirAnimaciones: false,
      estiloMapa: 'automatico', radioCercanos: 1000, capaBasureros: true, capaRutasCerca: true, filtroInicial: 'todo',
      hora24: true, avisosGenerales: true, avisosMisPuntos: true };
    await assertSucceeds(setDoc(doc(como('ana'), 'usuarios/ana'), { preferencias }, { merge: true }));
  });

  test('reportar un basurero como la app', async () => {
    await assertSucceeds(addDoc(collection(como('beto'), 'reportes'), reporteDeLaApp()));
  });
});

describe('forma de los datos: lo que no escribe la app se rechaza', () => {
  test('campos que la app no usa', async () => {
    await assertFails(nuevoPunto(puntoDeLaApp({ destacado: true })));
    await assertFails(updateDoc(doc(como('ana'), 'usuarios/ana'), { insignia: 'oro' }));
    await assertFails(addDoc(collection(como('beto'), 'reportes'), reporteDeLaApp({ prioridad: 'alta' })));
  });

  test('textos demasiado largos', async () => {
    await assertFails(nuevoPunto(puntoDeLaApp({ telefono: '7'.repeat(500) })));
    await assertFails(nuevoPunto(puntoDeLaApp({ nombreBusqueda: 'x'.repeat(500) })));
    await assertFails(addDoc(collection(como('beto'), 'reportes'), reporteDeLaApp({ nombrePunto: 'x'.repeat(500) })));
  });

  test('materiales desconocidos u horarios gigantes', async () => {
    await assertFails(nuevoPunto(puntoDeLaApp({ tiposResiduo: ['uranio'] })));
    const horario = Array.from({ length: 100 }, () => ({ dias: [1], abre: '08:00', cierra: '09:00' }));
    await assertFails(nuevoPunto(puntoDeLaApp({ horario })));
  });

  test('fechas inventadas en vez de la hora del servidor', async () => {
    await assertFails(nuevoPunto(puntoDeLaApp({ creadoEn: Timestamp.fromDate(new Date('2020-01-01')) })));
    await assertFails(nuevoPunto(puntoDeLaApp({ actualizadoEn: Timestamp.fromDate(new Date('2020-01-01')) })));
  });

  test('un usuario no firma como revisor ni se pone motivo de rechazo', async () => {
    await assertFails(nuevoPunto(puntoDeLaApp({ revisadoPor: 'ana' })));
    await assertFails(nuevoPunto(puntoDeLaApp({ motivoRechazo: 'nada' })));
    await assertFails(updateDoc(doc(como('ana'), 'puntos_reciclaje/pendienteAna'), { revisadoPor: 'ana' }));
  });

  test('perfil con nombre vacío, tipo inventado o preferencias enormes', async () => {
    await assertFails(updateDoc(doc(como('ana'), 'usuarios/ana'), { nombre: '' }));
    await assertFails(updateDoc(doc(como('ana'), 'usuarios/ana'), { tipo: 'gobierno' }));
    const enormes = Object.fromEntries(Array.from({ length: 50 }, (_, i) => [`clave${i}`, i]));
    await assertFails(setDoc(doc(como('ana'), 'usuarios/ana'), { preferencias: enormes }, { merge: true }));
  });

  test('reporte con id de basurero que no es número', async () => {
    await assertFails(addDoc(collection(como('beto'), 'reportes'), reporteDeLaApp({ idContenedor: 'abc' })));
  });
});
