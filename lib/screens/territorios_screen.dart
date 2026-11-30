import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../territorios.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../textos.dart';

/// Elegir de qué zonas quieres noticias y avisos: todo el país, una
/// provincia, varias o comunidades enteras.
class TerritoriosScreen extends StatelessWidget {
  const TerritoriosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sel = st.territoriosSeguidos;
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text(tr('Tu zona'))),
      body: ListView(
        padding: margenLista(context, 16, 8, 16),
        children: [
          Text(
            tr('Lo que afecta a todo el país te llega siempre. Si eliges zonas, '
            'verás además lo que les afecta solo a ellas, y nada de otras '
            'zonas.'),
            style: tt.bodyLarge,
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: sel.isEmpty,
            onChanged: (_) => st.seguirTodoElPais(),
            title: const Text(tr('Todo el país')),
            subtitle: const Text(tr('Ves lo de todas las provincias')),
          ),
          if (sel.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final id in sel)
                  InputChip(
                    label: Text(nombreTerritorio(id)),
                    onDeleted: () => st.alternarTerritorio(id),
                  ),
              ],
            ),
          ],
          const TituloSeccion(tr('Elige provincias o comunidades')),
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
          const SizedBox(height: 12),
          Text(
            tr('Los avisos al móvil usarán esta misma elección cuando lleguen.'),
            style: TextStyle(color: t.suave),
          ),
        ],
      ),
    );
  }

  String? _resumen(Comunidad c, Set<String> sel) {
    if (sel.contains(c.id)) return tr('Toda la comunidad');
    final n = c.provincias.where((p) => sel.contains(p.id)).length;
    if (n == 0) return null;
    return n == 1 ? tr('1 provincia') : '$n provincias';
  }
}
