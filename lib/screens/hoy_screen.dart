import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/hecho_card.dart';

class HoyScreen extends StatelessWidget {
  const HoyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final entradas = st.datos?.entradas ?? [];
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    if (entradas.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final e = entradas.first;
    return RefreshIndicator(
      onRefresh: st.actualizar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            'ENTRADA Nº ${e.numero}',
            style: TextStyle(
              letterSpacing: 2,
              fontWeight: FontWeight.w800,
              color: t.acento,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(fechaLarga(e.fecha), style: tt.headlineMedium),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.only(left: 12),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: t.acento, width: 3)),
            ),
            child: Text(
              e.resumen,
              style: tt.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
            ),
          ),
          const SizedBox(height: 16),
          for (final h in e.hechos) ...[
            HechoCard(h),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
          Text(
            'Solo publicamos hechos oficiales o confirmados por varios medios '
            'de distintas líneas. Nada de rumores.',
            textAlign: TextAlign.center,
            style: TextStyle(color: t.suave, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
