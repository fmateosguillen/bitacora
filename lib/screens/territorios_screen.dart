import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../territorios.dart';
import '../theme.dart';
import '../widgets/comunes.dart';

/// Elegir de qué zonas quieres noticias y avisos: todo el país, una
/// provincia, varias o comunidades enteras.
class TerritoriosScreen extends StatelessWidget {
  const TerritoriosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sel = st.zonas;
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Tu zona')),
      body: ListView(
        padding: margenLista(context, 16, 8, 16),
        children: [
          Text('¿Qué noticias quieres ver?', style: tt.titleLarge),
          const SizedBox(height: 4),
          RadioGroup<ModoZona>(
            groupValue: st.modoZona,
            onChanged: (m) => st.setModoZona(m!),
            child: const Column(
              children: [
                RadioListTile(
                  contentPadding: EdgeInsets.zero,
                  value: ModoZona.todo,
                  title: Text('Todo'),
                  subtitle: Text(
                    'Ves todas las noticias. Ejemplo: aunque vivas en Andalucía, '
                    'también verás una ley que solo afecta a Cataluña.',
                  ),
                ),
                RadioListTile(
                  contentPadding: EdgeInsets.zero,
                  value: ModoZona.espanaYZona,
                  title: Text('España y mi zona'),
                  subtitle: Text(
                    'Ves lo que afecta a toda España y lo de tu zona. Ejemplo: '
                    'si eliges Andalucía, ves las leyes para todo el país y lo '
                    'de Andalucía, pero no lo que solo afecta a Cataluña.',
                  ),
                ),
                RadioListTile(
                  contentPadding: EdgeInsets.zero,
                  value: ModoZona.soloZona,
                  title: Text('Solo las de mi zona'),
                  subtitle: Text(
                    'Ves solo lo de tu zona. Ejemplo: si eliges Andalucía, '
                    'solo ves lo de Andalucía, ni siquiera las leyes para '
                    'todo el país.',
                  ),
                ),
              ],
            ),
          ),
          if (st.modoZona != ModoZona.todo) ...[
            const TituloSeccion('¿Cuál es tu zona?'),
            Text(
              st.zonas.isEmpty
                  ? 'Toca tu comunidad y marca la provincia, o la comunidad '
                        'entera. Puedes elegir varias.'
                  : 'Has elegido:',
              style: tt.bodyLarge,
            ),
            if (st.zonas.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final id in st.zonas)
                    InputChip(
                      label: Text(nombreTerritorio(id)),
                      onDeleted: () => st.alternarTerritorio(id),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            for (final c in comunidades)
              if (c.uniprovincial)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: sel.contains(c.id),
                  onChanged: (_) => st.alternarTerritorio(c.id),
                  title: Text(c.nombre),
                )
              else
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(c.nombre),
                  subtitle: _resumen(c, sel) == null
                      ? null
                      : Text(
                          _resumen(c, sel)!,
                          style: TextStyle(color: t.acento),
                        ),
                  children: [
                    CheckboxListTile(
                      value: sel.contains(c.id),
                      onChanged: (_) => st.alternarTerritorio(c.id),
                      title: Text('Toda ${c.nombre}'),
                    ),
                    for (final p in c.provincias)
                      CheckboxListTile(
                        value: sel.contains(c.id) || sel.contains(p.id),
                        onChanged: sel.contains(c.id)
                            ? null
                            : (_) => st.alternarTerritorio(p.id),
                        title: Text(p.nombre),
                      ),
                  ],
                ),
          ],
          const SizedBox(height: 12),
          Text(
            'Los avisos al móvil usarán esta misma elección cuando lleguen.',
            style: TextStyle(color: t.suave),
          ),
        ],
      ),
    );
  }

  String? _resumen(Comunidad c, Set<String> sel) {
    if (sel.contains(c.id)) return 'Toda la comunidad';
    final n = c.provincias.where((p) => sel.contains(p.id)).length;
    if (n == 0) return null;
    return n == 1 ? '1 provincia' : '$n provincias';
  }
}
