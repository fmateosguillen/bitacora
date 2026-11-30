import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/hecho_card.dart';

/// Histórico día a día, con buscador y filtros.
class BitacoraScreen extends StatefulWidget {
  const BitacoraScreen({super.key});

  @override
  State<BitacoraScreen> createState() => _BitacoraScreenState();
}

class _BitacoraScreenState extends State<BitacoraScreen> {
  String? _tipo;
  String? _partido;
  String _busqueda = '';

  @override
  Widget build(BuildContext context) {
    final d = AppScope.of(context).datos;
    if (d == null) return const SizedBox.shrink();
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    final q = _busqueda.toLowerCase();

    final partidosConHechos = <String>{
      for (final e in d.entradas)
        for (final h in e.hechos) ...h.partidos,
    };

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Bitácora', style: tt.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'Todo lo ocurrido desde las elecciones del 29 de noviembre de 2026.',
          style: TextStyle(color: t.suave, fontSize: 16),
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: InputDecoration(
            hintText: 'Buscar (por ejemplo, «Senado»)',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: t.hoja,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide(color: t.linea),
            ),
          ),
          onChanged: (v) => setState(() => _busqueda = v),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final e in nombresTipo.entries) ...[
                FilterChip(
                  label: Text(e.value),
                  selected: _tipo == e.key,
                  onSelected: (s) => setState(() => _tipo = s ? e.key : null),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final p in d.congreso.partidos.where(
                (p) => partidosConHechos.contains(p.id),
              )) ...[
                FilterChip(
                  avatar: CircleAvatar(
                    backgroundColor: colorHex(p.color),
                    radius: 6,
                  ),
                  label: Text(p.nombre),
                  selected: _partido == p.id,
                  onSelected: (s) => setState(() => _partido = s ? p.id : null),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        for (final e in d.entradas)
          ...() {
            final hechos = e.hechos.where((h) {
              if (_tipo != null && h.tipo != _tipo) return false;
              if (_partido != null && !h.partidos.contains(_partido)) {
                return false;
              }
              if (q.isNotEmpty &&
                  !'${h.titulo} ${h.resumen} ${h.queSignifica}'
                      .toLowerCase()
                      .contains(q)) {
                return false;
              }
              return true;
            }).toList();
            if (hechos.isEmpty) return <Widget>[];
            return <Widget>[
              TituloSeccion('Entrada nº ${e.numero} · ${fechaCorta(e.fecha)}'),
              for (final h in hechos) ...[
                HechoCard(h),
                const SizedBox(height: 10),
              ],
            ];
          }(),
      ],
    );
  }
}
