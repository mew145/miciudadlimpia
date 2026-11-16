/// Catálogo "¿Dónde va esto?": objetos cotidianos y a dónde llevarlos.
library;

import '../data/modelos.dart' show normalizarBusqueda;
import 'residuos.dart';

enum DestinoObjeto {
  reciclable('Se recicla'),
  puntoVerde('Llévalo al Punto Verde Central'),
  basuraComun('Va con la basura común'),
  organico('Orgánico: compost o basura común');

  const DestinoObjeto(this.nombre);
  final String nombre;
}

class ObjetoCotidiano {
  const ObjetoCotidiano(this.nombre, this.destino, this.consejo, {this.residuo, this.sinonimos = const []});
  final String nombre;
  final DestinoObjeto destino;
  final TipoResiduo? residuo;
  final String consejo;
  final List<String> sinonimos;
}

const catalogoObjetos = <ObjetoCotidiano>[
  ObjetoCotidiano(
    'Botella de plástico',
    DestinoObjeto.reciclable,
    'Vacíala, enjuágala y aplástala. La tapa también va al plástico.',
    residuo: TipoResiduo.plastico,
    sinonimos: ['pet', 'refresco', 'gaseosa', 'agua'],
  ),
  ObjetoCotidiano(
    'Bolsa plástica',
    DestinoObjeto.reciclable,
    'Solo si está limpia y seca. Junta varias dentro de una sola.',
    residuo: TipoResiduo.plastico,
    sinonimos: ['nylon', 'bolsa de mercado', 'bolsita'],
  ),
  ObjetoCotidiano(
    'Envase de yogur',
    DestinoObjeto.reciclable,
    'Enjuágalo; con restos de comida ya no se recicla.',
    residuo: TipoResiduo.plastico,
    sinonimos: ['vaso de yogurt', 'pote'],
  ),
  ObjetoCotidiano(
    'Envase de detergente o shampoo',
    DestinoObjeto.reciclable,
    'Vacíalo bien y ciérralo con su tapa.',
    residuo: TipoResiduo.plastico,
    sinonimos: ['lavandina', 'jabón líquido', 'champú'],
  ),
  ObjetoCotidiano(
    'Tapas de plástico',
    DestinoObjeto.reciclable,
    'Van al plástico. Algunas campañas las juntan aparte.',
    residuo: TipoResiduo.plastico,
    sinonimos: ['tapitas', 'tapa de botella'],
  ),
  ObjetoCotidiano(
    'Plastoformo',
    DestinoObjeto.basuraComun,
    'Casi nadie lo recibe en La Paz. Evítalo: pide tus comidas en tu propio táper.',
    sinonimos: ['tecnopor', 'unicel', 'bandeja de comida', 'icopor'],
  ),
  ObjetoCotidiano(
    'Cubiertos y sorbetes descartables',
    DestinoObjeto.basuraComun,
    'Son muy pequeños y livianos para reciclarse.',
    sinonimos: ['bombilla', 'pajita', 'tenedor de plástico', 'cucharilla'],
  ),
  ObjetoCotidiano(
    'Periódico',
    DestinoObjeto.reciclable,
    'Seco y sin mezclar con restos de comida.',
    residuo: TipoResiduo.papel,
    sinonimos: ['diario', 'revista'],
  ),
  ObjetoCotidiano(
    'Hojas y cuadernos',
    DestinoObjeto.reciclable,
    'Quita los espirales de metal si puedes.',
    residuo: TipoResiduo.papel,
    sinonimos: ['papel bond', 'fotocopias', 'cuaderno'],
  ),
  ObjetoCotidiano(
    'Caja de cartón',
    DestinoObjeto.reciclable,
    'Desármala y aplánala para que ocupe menos.',
    residuo: TipoResiduo.papel,
    sinonimos: ['carton', 'caja de zapatos', 'caja de cereal'],
  ),
  ObjetoCotidiano(
    'Maple de huevos',
    DestinoObjeto.reciclable,
    'Si es de cartón, va con el papel.',
    residuo: TipoResiduo.papel,
    sinonimos: ['cubeta de huevos', 'bandeja de huevos'],
  ),
  ObjetoCotidiano(
    'Caja de pizza',
    DestinoObjeto.basuraComun,
    'Si está manchada de grasa no se recicla. Recorta las partes limpias.',
    sinonimos: ['pizza'],
  ),
  ObjetoCotidiano(
    'Envase de leche o jugo (Tetra Pak)',
    DestinoObjeto.reciclable,
    'Enjuágalo y aplánalo. Se recicla con el papel y cartón donde lo reciben; pregunta en el punto.',
    residuo: TipoResiduo.papel,
    sinonimos: ['tetrapak', 'caja de leche', 'caja de jugo'],
  ),
  ObjetoCotidiano(
    'Servilletas y papel higiénico usados',
    DestinoObjeto.basuraComun,
    'El papel sucio o húmedo no se recicla.',
    sinonimos: ['servilleta', 'papel higienico', 'pañuelo', 'toalla de papel'],
  ),
  ObjetoCotidiano(
    'Botella de vidrio',
    DestinoObjeto.reciclable,
    'Sin tapa y enjuagada. La etiqueta puede quedarse.',
    residuo: TipoResiduo.vidrio,
    sinonimos: ['cerveza', 'vino', 'singani'],
  ),
  ObjetoCotidiano(
    'Frasco de vidrio',
    DestinoObjeto.reciclable,
    'Quita la tapa metálica y ponla con los metales.',
    residuo: TipoResiduo.vidrio,
    sinonimos: ['frasco de mermelada', 'frasco de café'],
  ),
  ObjetoCotidiano(
    'Vidrio de ventana o espejo',
    DestinoObjeto.basuraComun,
    'No es igual al vidrio de envases. Envuélvelo en papel o cartón para que nadie se corte.',
    sinonimos: ['espejo', 'vidrio roto', 'vaso roto', 'ventana'],
  ),
  ObjetoCotidiano(
    'Foco o fluorescente',
    DestinoObjeto.puntoVerde,
    'Algunos tienen mercurio; no los rompas ni los botes a la calle.',
    sinonimos: ['foco ahorrador', 'tubo fluorescente', 'bombilla de luz'],
  ),
  ObjetoCotidiano(
    'Lata de refresco o cerveza',
    DestinoObjeto.reciclable,
    'Aplástala para que ocupe menos.',
    residuo: TipoResiduo.metal,
    sinonimos: ['lata de aluminio', 'lata'],
  ),
  ObjetoCotidiano(
    'Lata de conserva',
    DestinoObjeto.reciclable,
    'Enjuágala y ten cuidado con los bordes.',
    residuo: TipoResiduo.metal,
    sinonimos: ['atún', 'sardina', 'lata de leche'],
  ),
  ObjetoCotidiano(
    'Papel aluminio',
    DestinoObjeto.reciclable,
    'Solo limpio. Haz una bola con varios trozos.',
    residuo: TipoResiduo.metal,
    sinonimos: ['aluminio'],
  ),
  ObjetoCotidiano(
    'Celular viejo',
    DestinoObjeto.puntoVerde,
    'Borra tus datos y quita la tarjeta SIM antes de entregarlo.',
    residuo: TipoResiduo.electronico,
    sinonimos: ['celular', 'teléfono', 'smartphone'],
  ),
  ObjetoCotidiano(
    'Cargador o cable',
    DestinoObjeto.puntoVerde,
    'Se recibe con los aparatos eléctricos y electrónicos.',
    residuo: TipoResiduo.electronico,
    sinonimos: ['cargador', 'cable usb', 'audífonos'],
  ),
  ObjetoCotidiano(
    'Computadora o impresora',
    DestinoObjeto.puntoVerde,
    'Llévala entera; no la desarmes.',
    residuo: TipoResiduo.electronico,
    sinonimos: ['laptop', 'monitor', 'teclado', 'impresora'],
  ),
  ObjetoCotidiano(
    'Electrodoméstico pequeño',
    DestinoObjeto.puntoVerde,
    'Licuadoras, planchas, radios y similares.',
    residuo: TipoResiduo.electronico,
    sinonimos: ['licuadora', 'plancha', 'radio', 'secadora'],
  ),
  ObjetoCotidiano(
    'Pilas y baterías',
    DestinoObjeto.puntoVerde,
    'Nunca a la basura común: contaminan. Guárdalas en un frasco hasta llevarlas.',
    residuo: TipoResiduo.pilas,
    sinonimos: ['pila', 'batería', 'bateria'],
  ),
  ObjetoCotidiano(
    'Aceite de cocina usado',
    DestinoObjeto.basuraComun,
    'No lo eches al lavaplatos: tapa las cañerías. Guárdalo en una botella cerrada.',
    residuo: TipoResiduo.aceite,
    sinonimos: ['aceite', 'manteca'],
  ),
  ObjetoCotidiano(
    'Cáscaras de fruta y verdura',
    DestinoObjeto.organico,
    'Sirven para compost en casa o en tu huerto.',
    residuo: TipoResiduo.organico,
    sinonimos: ['cáscara', 'restos de comida', 'verdura', 'fruta'],
  ),
  ObjetoCotidiano(
    'Borra de café y bolsitas de té',
    DestinoObjeto.organico,
    'Buen abono para plantas.',
    residuo: TipoResiduo.organico,
    sinonimos: ['café', 'té', 'mate'],
  ),
  ObjetoCotidiano(
    'Cáscaras de huevo',
    DestinoObjeto.organico,
    'Tritúralas antes de ponerlas en el compost.',
    residuo: TipoResiduo.organico,
    sinonimos: ['huevo'],
  ),
  ObjetoCotidiano(
    'Pañales',
    DestinoObjeto.basuraComun,
    'Envuélvelos bien antes de botarlos.',
    sinonimos: ['pañal', 'toallas higiénicas'],
  ),
  ObjetoCotidiano(
    'Ropa vieja',
    DestinoObjeto.basuraComun,
    'Si está en buen estado, dónala. Si no, úsala como trapo antes de botarla.',
    sinonimos: ['ropa', 'zapatos', 'textil'],
  ),
  ObjetoCotidiano(
    'Medicamentos vencidos',
    DestinoObjeto.basuraComun,
    'No los botes al inodoro. Pregunta en tu farmacia si los recibe.',
    sinonimos: ['remedios', 'pastillas', 'jarabe'],
  ),
  ObjetoCotidiano(
    'Colillas de cigarro',
    DestinoObjeto.basuraComun,
    'Apágalas bien. Nunca al suelo ni a las alcantarillas.',
    sinonimos: ['cigarro', 'pucho'],
  ),
];

/// Objetos cuyo nombre o sinónimos contienen el texto. Primero los que empiezan con él.
List<ObjetoCotidiano> buscarObjeto(String texto) {
  final q = normalizarBusqueda(texto);
  if (q.length < 2) return const [];
  final empiezan = <ObjetoCotidiano>[];
  final contienen = <ObjetoCotidiano>[];
  for (final o in catalogoObjetos) {
    final nombres = [o.nombre, ...o.sinonimos].map(normalizarBusqueda);
    if (nombres.any((n) => n.startsWith(q))) {
      empiezan.add(o);
    } else if (nombres.any((n) => n.contains(q))) {
      contienen.add(o);
    }
  }
  return [...empiezan, ...contienen];
}
