import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../screens/gobierno_screen.dart';
import '../theme.dart';

/// Cabecera fija: quién gobierna ahora y en qué paso estamos.
class GobiernoBanner extends StatelessWidget {
  const GobiernoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final g = AppScope.of(context).datos?.gobierno;
    final t = Tinta.of(context);
    if (g == null) return const SizedBox.shrink();
    final idx = g.fases.indexWhere((f) => f.estado == 'actual');
    return Material(
      color: t.hoja,
      child: InkWell(
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const GobiernoScreen())),
        child: Container(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: t.linea)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 12),
          child: Row(
            children: [
              Icon(Icons.account_balance_outlined, color: t.acento, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      g.titulo,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      g.presidente,
                      style: TextStyle(fontSize: 15, color: t.suave),
                    ),
                    const SizedBox(height: 6),
                    Semantics(
                      label:
                          'Paso ${idx + 1} de ${g.fases.length}: '
                          '${idx >= 0 ? g.fases[idx].nombre : ''}',
                      child: Row(
                        children: [
                          for (var i = 0; i < g.fases.length; i++) ...[
                            Expanded(
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  color: i < idx
                                      ? t.texto
                                      : i == idx
                                      ? t.acento
                                      : t.linea,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                            if (i < g.fases.length - 1)
                              const SizedBox(width: 3),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (idx >= 0)
                      Text(
                        'Ahora: ${g.fases[idx].nombre}',
                        style: TextStyle(fontSize: 13, color: t.suave),
                      ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: t.suave),
            ],
          ),
        ),
      ),
    );
  }
}
