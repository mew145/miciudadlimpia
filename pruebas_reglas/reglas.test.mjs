// Pruebas de firestore.rules contra el emulador.
// Ejecutar desde la raíz:  npm --prefix pruebas_reglas test
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';

import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { doc, GeoPoint, getDoc, setDoc, updateDoc, deleteDoc, collection, addDoc } from 'firebase/firestore';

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
