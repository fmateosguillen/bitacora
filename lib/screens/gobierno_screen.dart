import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/comunes.dart';

class GobiernoScreen extends StatelessWidget {
  const GobiernoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = AppScope.of(context).datos!;
    final g = d.gobierno;
    final c = d.congreso;
    final tt = Theme.of(context).textTheme;
    final t = Tinta.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Gobierno')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(g.titulo, style: tt.headlineSmall),
          Text(g.presidente, style: tt.titleMedium?.copyWith(color: t.suave)),
          const SizedBox(height: 12),
          Text(g.explicacion, style: tt.bodyLarge),
          const TituloSeccion('Hasta el nuevo Gobierno'),
          for (var i = 0; i < g.fases.length; i++) _PasoFase(g.fases[i], ultimo: i == g.fases.length - 1),
          const TituloSeccion('Así queda el Congreso'),
          _BarraEscanos(c),
          const SizedBox(height: 8),
          Text(c.nota, style: tt.bodyMedium?.copyWith(color: t.suave)),
          const SizedBox(height: 8),
          Text('Participación: ${c.participacion.toStringAsFixed(2).replaceAll('.', ',')} %',
              style: tt.bodyMedium),
          const SizedBox(height: 12),
          for (final p in c.partidos) _FilaPartido(p),
          const TituloSeccion('Fuentes'),
          ListaFuentes([...g.fuentes, ...c.fuentes]),
        ],
      ),
    );
  }
}

class _PasoFase extends StatelessWidget {
  final Fase f;
  final bool ultimo;
  const _PasoFase(this.f, {required this.ultimo});

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final hecho = f.estado == 'hecho';
    final actual = f.estado == 'actual';
    final color = hecho ? t.texto : actual ? t.acento : t.linea;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 28,
          child: Column(children: [
            Icon(
              hecho ? Icons.check_circle : actual ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: color,
              size: 22,
            ),
            if (!ultimo) Expanded(child: Container(width: 2, color: t.linea)),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                [
                  f.nombre,
                  if (f.fecha != null) fechaCorta(f.fecha!),
                  if (actual) 'AHORA',
                ].join(' · '),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: actual ? t.acento : t.texto,
                ),
              ),
              const SizedBox(height: 2),
              Text(f.explicacion, style: TextStyle(color: t.suave, fontSize: 15, height: 1.4)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _BarraEscanos extends StatelessWidget {
  final Congreso c;
  const _BarraEscanos(this.c);

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    return Semantics(
      label: 'Reparto de los ${c.total} escaños. La mayoría absoluta son ${c.mayoria}.',
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        final xMayoria = w * c.mayoria / c.total;
        return SizedBox(
          height: 52,
          child: Stack(children: [
            Positioned(
              top: 14,
              left: 0,
              right: 0,
              height: 26,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Row(children: [
                  for (final p in c.partidos)
                    Expanded(flex: p.escanos, child: Container(color: colorHex(p.color))),
                ]),
              ),
            ),
            Positioned(
              left: xMayoria - 1,
              top: 8,
              bottom: 8,
              child: Container(width: 2, color: t.texto),
            ),
            Positioned(
              left: (xMayoria - 60).clamp(0, w - 120),
              top: 0,
              width: 120,
              child: Text('Mayoría: ${c.mayoria}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
            ),
          ]),
        );
      }),
    );
  }
}

class _FilaPartido extends StatelessWidget {
  final Partido p;
  const _FilaPartido(this.p);

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final dif = p.escanos2023 == null ? null : p.escanos - p.escanos2023!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: colorHex(p.color), shape: BoxShape.circle)),
        const SizedBox(width: 10),
        Expanded(child: Text(p.nombre, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
        Text('${p.escanos}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        SizedBox(
          width: 64,
          child: Text(
            dif == null ? 'nuevo' : dif == 0 ? '=' : (dif > 0 ? '+$dif' : '$dif'),
            textAlign: TextAlign.right,
            style: TextStyle(color: t.suave, fontSize: 14),
          ),
        ),
        SizedBox(
          width: 68,
          child: Text('${p.voto.toStringAsFixed(2).replaceAll('.', ',')} %',
              textAlign: TextAlign.right, style: TextStyle(color: t.suave, fontSize: 14)),
        ),
      ]),
    );
  }
}
