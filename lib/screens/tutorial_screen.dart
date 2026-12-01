import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/comunes.dart';

class _Paso {
  final IconData icono;
  final String titulo;
  final String texto;
  final Widget? extra;
  const _Paso(this.icono, this.titulo, this.texto, [this.extra]);
}

/// Recorrido corto por la app. Sale la primera vez, después de la
/// bienvenida, y se puede volver a ver desde Ajustes.
class TutorialScreen extends StatefulWidget {
  /// Qué hacer al terminar (o al saltarlo).
  final VoidCallback alTerminar;
  const TutorialScreen({super.key, required this.alTerminar});

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final _pagina = PageController();
  int _actual = 0;

  static final _pasos = <_Paso>[
    const _Paso(
      Icons.home_outlined,
      'Inicio',
      'Es tu punto de partida. Ahí están todas las secciones, cada una con una '
          'frase que explica para qué sirve. Si te pierdes, toca «Inicio» en la '
          'barra de abajo y vuelves aquí.',
    ),
    const _Paso(
      Icons.today_outlined,
      'Hoy',
      'Cada mañana, lo importante de la política en pocas tarjetas. Toca una '
          'para leer «¿Qué significa?»: a quién afecta y cómo, en tu día a día.',
    ),
    _Paso(
      Icons.verified_outlined,
      'Los sellos',
      'Cada noticia lleva un sello. «Oficial» si sale de un documento oficial, '
          'como el BOE. «Contrastado» si lo confirman varios medios de líneas '
          'distintas y el propio protagonista. Nada de rumores.',
      Wrap(
        spacing: 12,
        alignment: WrapAlignment.center,
        children: const [Sello('oficial'), Sello('contrastado')],
      ),
    ),
    const _Paso(
      Icons.account_balance_outlined,
      'La cabecera',
      'Arriba ves quién gobierna y en qué paso estamos: recuento, Cortes, '
          'investidura… Tócala para ver qué significa cada paso.',
    ),
    const _Paso(
      Icons.search,
      'Buscar',
      'Abre la Bitácora: todo lo ocurrido, día a día. Busca como lo dirías: «vivienda en '
          'Sevilla», «qué pasó con el PSOE» o «leyes con Rajoy». También hay '
          'filtros por tema, partido, zona y fechas.',
    ),
    const _Paso(
      Icons.explore_outlined,
      'Promesas',
      'Lo que prometió cada partido y si lo cumple: verde si está cumplido, '
          'amarillo si va a medias y gris si no se ha cumplido.',
    ),
    const _Paso(
      Icons.tune,
      'Ajustes',
      'Agranda la letra, elige tu zona y los partidos que quieres seguir, y '
          'avísanos si ves algún fallo. Puedes volver a ver esta guía desde ahí.',
    ),
  ];

  bool get _ultimo => _actual == _pasos.length - 1;

  void _siguiente() {
    if (_ultimo) {
      widget.alTerminar();
    } else {
      _pagina.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _pagina.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: widget.alTerminar,
                child: const Text('Saltar'),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pagina,
                onPageChanged: (i) => setState(() => _actual = i),
                children: [
                  for (final p in _pasos)
                    ListView(
                      padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
                      children: [
                        Center(
                          child: Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: t.acento, width: 2),
                            ),
                            child: Icon(p.icono, size: 48, color: t.acento),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          p.titulo,
                          textAlign: TextAlign.center,
                          style: tt.headlineMedium,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          p.texto,
                          textAlign: TextAlign.center,
                          style: tt.bodyLarge,
                        ),
                        if (p.extra != null) ...[
                          const SizedBox(height: 20),
                          p.extra!,
                        ],
                      ],
                    ),
                ],
              ),
            ),
            Semantics(
              label: 'Paso ${_actual + 1} de ${_pasos.length}',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _pasos.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _actual ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _actual ? t.acento : t.linea,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onPressed: _siguiente,
                child: Text(_ultimo ? 'Empezar' : 'Siguiente'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
