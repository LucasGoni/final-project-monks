import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/constants/app_breakpoints.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_version.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

class CompareVersionsScreen extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final left = ref.watch(
      firestoreDocumentVersionProvider((
        documentId: documentId,
        versionId: leftVersion,
      )),
    );
    final right = ref.watch(
      firestoreDocumentVersionProvider((
        documentId: documentId,
        versionId: rightVersion,
      )),
    );

    return PageContainer(
      child: left.when(
        data: (leftData) => right.when(
          data: (rightData) => _CompareView(
            currentVersion: leftData,
            documentId: documentId,
            selectedVersion: rightData,
          ),
          error: (_, _) => const ErrorStateView(
            message: 'No pudimos cargar la versiÃ³n seleccionada.',
          ),
          loading: () => const LoadingStateView(),
        ),
        error: (_, _) => const ErrorStateView(
          message: 'No pudimos cargar la versiÃ³n actual.',
        ),
        loading: () => const LoadingStateView(),
      ),
    );
  }
}

class _CompareView extends StatelessWidget {
  const _CompareView({
    required this.currentVersion,
    required this.documentId,
    required this.selectedVersion,
  });

  final DocumentVersion currentVersion;
  final String documentId;
  final DocumentVersion selectedVersion;

  @override
  Widget build(BuildContext context) {
    final comparison = _buildWordComparison(
      currentVersion.markdownContent ?? '',
      selectedVersion.markdownContent ?? '',
    );
    final leftLines = _buildStyledLines(
      currentVersion.markdownContent ?? '',
      comparison.leftWords,
    );
    final rightLines = _buildStyledLines(
      selectedVersion.markdownContent ?? '',
      comparison.rightWords,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < AppBreakpoints.desktop;

        return ListView(
          children: <Widget>[
            Text(
              'Comparar versiones',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 24),
            if (compact) ...[
              _VersionHeader(title: 'VersiÃ³n actual', version: currentVersion),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  'VS',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 12),
              _VersionHeader(
                title: 'VersiÃ³n seleccionada',
                version: selectedVersion,
              ),
            ] else
              Row(
                children: <Widget>[
                  Expanded(
                    child: _VersionHeader(
                      title: 'VersiÃ³n actual',
                      version: currentVersion,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Text('VS'),
                  ),
                  Expanded(
                    child: _VersionHeader(
                      title: 'VersiÃ³n seleccionada',
                      version: selectedVersion,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 18),
            if (compact) ...[
              _ComparisonPanel(lines: leftLines),
              const SizedBox(height: 16),
              _ComparisonPanel(lines: rightLines),
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: _ComparisonPanel(lines: leftLines)),
                  const SizedBox(width: 28),
                  Expanded(child: _ComparisonPanel(lines: rightLines)),
                ],
              ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 24,
              runSpacing: 8,
              children: const <Widget>[
                _LegendDot(color: AppColors.success, label: 'Coincide'),
                _LegendDot(color: AppColors.danger, label: 'Cambios'),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: compact ? double.infinity : 220,
              child: AppPrimaryButton(
                label: 'Restaurar versiÃ³n',
                onPressed: selectedVersion.isCurrent
                    ? null
                    : () => context.goNamed(
                        AppRouteNames.versionsRestore,
                        pathParameters: <String, String>{
                          'documentId': documentId,
                        },
                        queryParameters: <String, String>{
                          'version': selectedVersion.id,
                        },
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _VersionHeader extends StatelessWidget {
  const _VersionHeader({required this.title, required this.version});

  final String title;
  final DocumentVersion version;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Text(
            version.versionLabel,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            '${version.author} Â· ${version.createdAtLabel}',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}

class _ComparisonPanel extends StatelessWidget {
  const _ComparisonPanel({required this.lines});

  final List<_StyledLine> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 260),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: lines
            .map(
              (line) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: RichText(
                  text: TextSpan(
                    style: _styleForLine(context, line.rawLine),
                    children: _buildWordSpans(
                      line.words,
                      _styleForLine(context, line.rawLine),
                    ),
                  ),
                ),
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
      mainAxisSize: MainAxisSize.min,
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

class _ComparisonWord {
  const _ComparisonWord({required this.matches, required this.text});

  final bool matches;
  final String text;
}

class _WordComparisonResult {
  const _WordComparisonResult({
    required this.leftWords,
    required this.rightWords,
  });

  final List<_ComparisonWord> leftWords;
  final List<_ComparisonWord> rightWords;
}

class _StyledLine {
  const _StyledLine({required this.rawLine, required this.words});

  final String rawLine;
  final List<_ComparisonWord> words;
}

_WordComparisonResult _buildWordComparison(
  String currentContent,
  String selectedContent,
) {
  final leftWords = _tokenizeWords(currentContent);
  final rightWords = _tokenizeWords(selectedContent);
  final matrix = List.generate(
    leftWords.length + 1,
    (_) => List<int>.filled(rightWords.length + 1, 0),
  );

  for (var i = leftWords.length - 1; i >= 0; i--) {
    for (var j = rightWords.length - 1; j >= 0; j--) {
      if (leftWords[i] == rightWords[j]) {
        matrix[i][j] = matrix[i + 1][j + 1] + 1;
      } else {
        matrix[i][j] = matrix[i + 1][j] >= matrix[i][j + 1]
            ? matrix[i + 1][j]
            : matrix[i][j + 1];
      }
    }
  }

  final leftResult = <_ComparisonWord>[];
  final rightResult = <_ComparisonWord>[];
  var i = 0;
  var j = 0;

  while (i < leftWords.length && j < rightWords.length) {
    if (leftWords[i] == rightWords[j]) {
      leftResult.add(_ComparisonWord(matches: true, text: leftWords[i]));
      rightResult.add(_ComparisonWord(matches: true, text: rightWords[j]));
      i++;
      j++;
      continue;
    }

    if (matrix[i + 1][j] >= matrix[i][j + 1]) {
      leftResult.add(_ComparisonWord(matches: false, text: leftWords[i]));
      i++;
    } else {
      rightResult.add(_ComparisonWord(matches: false, text: rightWords[j]));
      j++;
    }
  }

  while (i < leftWords.length) {
    leftResult.add(_ComparisonWord(matches: false, text: leftWords[i]));
    i++;
  }

  while (j < rightWords.length) {
    rightResult.add(_ComparisonWord(matches: false, text: rightWords[j]));
    j++;
  }

  return _WordComparisonResult(leftWords: leftResult, rightWords: rightResult);
}

List<String> _tokenizeWords(String text) {
  final normalized = text
      .replaceAll('\r\n', ' ')
      .replaceAll('\n', ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
  if (normalized.isEmpty) {
    return const <String>[];
  }

  return normalized.split(' ');
}

List<_StyledLine> _buildStyledLines(
  String markdown,
  List<_ComparisonWord> words,
) {
  final lines = markdown.replaceAll('\r\n', '\n').split('\n');
  final styledLines = <_StyledLine>[];
  var wordIndex = 0;

  for (final rawLine in lines) {
    final trimmed = rawLine.trim();
    if (trimmed.isEmpty) {
      continue;
    }

    final lineWords = _tokenizeWordsForLine(rawLine);
    final currentWords = <_ComparisonWord>[];

    for (final lineWord in lineWords) {
      if (wordIndex >= words.length) {
        currentWords.add(_ComparisonWord(matches: false, text: lineWord));
        continue;
      }

      currentWords.add(
        _ComparisonWord(matches: words[wordIndex].matches, text: lineWord),
      );
      wordIndex++;
    }

    styledLines.add(_StyledLine(rawLine: rawLine, words: currentWords));
  }

  if (styledLines.isEmpty && words.isNotEmpty) {
    styledLines.add(_StyledLine(rawLine: '', words: words));
  }

  return styledLines;
}

List<String> _tokenizeWordsForLine(String line) {
  final normalized = line.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (normalized.isEmpty) {
    return const <String>[];
  }
  return normalized.split(' ');
}

TextStyle? _styleForLine(BuildContext context, String rawLine) {
  final normalized = rawLine.trimLeft();

  if (normalized.startsWith('### ')) {
    return Theme.of(context).textTheme.titleLarge?.copyWith(height: 1.5);
  }
  if (normalized.startsWith('## ')) {
    return Theme.of(context).textTheme.headlineSmall?.copyWith(height: 1.5);
  }
  if (normalized.startsWith('# ')) {
    return Theme.of(context).textTheme.headlineMedium?.copyWith(height: 1.4);
  }

  return Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.7);
}

List<InlineSpan> _buildWordSpans(
  List<_ComparisonWord> words,
  TextStyle? baseStyle,
) {
  final spans = <InlineSpan>[];

  for (var index = 0; index < words.length; index++) {
    final word = words[index];
    spans.add(
      TextSpan(
        text: word.text,
        style: baseStyle?.copyWith(
          color: word.matches ? AppColors.success : AppColors.danger,
        ),
      ),
    );

    if (index < words.length - 1) {
      spans.add(TextSpan(text: ' ', style: baseStyle));
    }
  }

  return spans;
}
