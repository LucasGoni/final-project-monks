import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';

/// Muestra una comparación visual entre dos versiones.
class CompareVersionsScreen extends StatelessWidget {
  const CompareVersionsScreen({
    required this.documentId,
    required this.variant,
    required this.leftVersion,
    required this.rightVersion,
    super.key,
  });

  final String documentId;
  final UiStateVariant variant;
  final String leftVersion;
  final String rightVersion;

  @override
  Widget build(BuildContext context) {
    return PageContainer(
      child: ListView(
        children: <Widget>[
          Text(
            'Comparar versiones',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 24),
          Row(
            children: <Widget>[
              Expanded(
                child: AppSecondaryButton(
                  label: 'Versión 4 (hace 1 día)',
                  onPressed: () => showAppSnackBar(
                    context,
                    'Comparando contra $leftVersion.',
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text('VS'),
              ),
              Expanded(
                child: AppSecondaryButton(
                  label: 'Versión 3 (actual)',
                  onPressed: () => showAppSnackBar(
                    context,
                    'Comparando contra $rightVersion.',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _DiffColumn(
                  color: AppColors.danger,
                  lines: const <String>[
                    '- Configurar flujo de datos',
                    '- Eventos clave',
                    '- Audiencias',
                  ],
                ),
              ),
              const SizedBox(width: 28),
              Expanded(
                child: _DiffColumn(
                  color: AppColors.success,
                  lines: const <String>[
                    '+ Configurar flujo de datos',
                    '+ Eventos recomendados',
                    '+ Audiencias',
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: const <Widget>[
              _LegendDot(color: AppColors.danger, label: 'Eliminado'),
              SizedBox(width: 24),
              _LegendDot(color: AppColors.success, label: 'Agregado'),
            ],
          ),
          const SizedBox(height: 24),
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 220,
              child: AppPrimaryButton(
                label: 'Restaurar versión',
                onPressed: () => context.goNamed(
                  AppRouteNames.versionsRestore,
                  pathParameters: <String, String>{'documentId': documentId},
                  queryParameters: <String, String>{'version': rightVersion},
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiffColumn extends StatelessWidget {
  const _DiffColumn({required this.color, required this.lines});

  final Color color;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 260),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: lines
            .map(
              (line) => Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Text(line, style: TextStyle(color: color, fontSize: 24)),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 8),
        Text(label),
      ],
    );
  }
}
