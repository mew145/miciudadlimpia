import 'package:flutter_test/flutter_test.dart';
import 'package:mi_ciudad_limpia/core/residuos.dart';

void main() {
  test('TipoResiduo.desdeClave reconoce las claves de Firestore', () {
    expect(TipoResiduo.desdeClave('plastico'), TipoResiduo.plastico);
    expect(TipoResiduo.desdeClave('electronico'), TipoResiduo.electronico);
    expect(TipoResiduo.desdeClave('desconocido'), TipoResiduo.otros);
  });

  group('FiltroResiduo.acepta', () {
    test('todo acepta cualquier punto', () {
      expect(FiltroResiduo.todo.acepta({TipoResiduo.vidrio}), isTrue);
    });
    test('papel y cartón acepta puntos con cualquiera de los dos', () {
      expect(FiltroResiduo.papelCarton.acepta({TipoResiduo.carton}), isTrue);
      expect(FiltroResiduo.papelCarton.acepta({TipoResiduo.papel}), isTrue);
      expect(FiltroResiduo.papelCarton.acepta({TipoResiduo.vidrio}), isFalse);
    });
    test('plástico rechaza un punto solo de vidrio', () {
      expect(FiltroResiduo.plastico.acepta({TipoResiduo.vidrio}), isFalse);
    });
  });

  test('residuosVisibles une papel y cartón en uno solo', () {
    expect(residuosVisibles({TipoResiduo.papel, TipoResiduo.carton, TipoResiduo.plastico}), [
      TipoResiduo.plastico,
      TipoResiduo.papel,
    ]);
  });
}
