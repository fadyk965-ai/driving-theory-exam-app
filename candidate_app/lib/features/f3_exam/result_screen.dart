import 'package:flutter/material.dart';

import '../../models/attempt.dart';
import '../../models/exam.dart';
import '../../services/attempt_service.dart';

// تعرض النتيجة النهائية من AttemptResult ومن حقول Exam وAttempt المتاحة فقط.
class CandidateResultScreen extends StatelessWidget {
  const CandidateResultScreen({
    super.key,
    required this.exam,
    required this.result,
    this.attempt,
  });

  final Exam exam;
  final AttemptResult result;
  final Attempt? attempt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final passed = result.showFinalScore && result.percentage >= 50;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: theme.colorScheme.surfaceContainerLowest,
        appBar: AppBar(title: const Text('نتيجة الامتحان')),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth >= 760 ? 24.0 : 16.0;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    24,
                    horizontalPadding,
                    32,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                color: passed
                                    ? theme.colorScheme.primaryContainer
                                    : theme.colorScheme.errorContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                passed
                                    ? Icons.emoji_events_rounded
                                    : Icons.flag_rounded,
                                size: 46,
                                color: passed
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.error,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              passed ? 'أحسنت!' : 'اكتمل الامتحان',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              exam.title,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 22),
                            if (result.showFinalScore) ...[
                              Text(
                                '${result.percentage}%',
                                style: theme.textTheme.displaySmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: passed
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.error,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${result.score} إجابات صحيحة من ${result.total}',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 16),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: result.percentage / 100,
                                  minHeight: 10,
                                ),
                              ),
                            ] else
                              const Text(
                                'تم إخفاء النتيجة النهائية لهذا الامتحان',
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (attempt != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondaryContainer
                                .withValues(alpha: .55),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              _ResultChip(
                                icon: Icons.help_outline_rounded,
                                label: '${attempt!.answeredCount} إجابات',
                              ),
                              _ResultChip(
                                icon: Icons.timer_outlined,
                                label: _formatDuration(
                                  attempt!.timeTakenSeconds,
                                ),
                              ),
                              _ResultChip(
                                icon: Icons.info_outline_rounded,
                                label: _statusLabel(attempt!.status),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => Navigator.of(
                            context,
                          ).popUntil((route) => route.isFirst),
                          icon: const Icon(Icons.home_rounded),
                          label: const Text('العودة إلى الامتحانات'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // يحول الثواني إلى دقائق وثواني ضمن الصياغة العربية للنتيجة.
  String _formatDuration(int seconds) {
    final duration = Duration(seconds: seconds);
    return '${duration.inMinutes} د ${duration.inSeconds.remainder(60)} ث';
  }

  // يطابق حالات AttemptStatus إلى تسميات عربية مدعومة بالحقول الحالية.
  String _statusLabel(String status) {
    switch (status) {
      case 'finished':
        return 'مكتمل';
      case 'timeout':
        return 'انتهى الوقت';
      case 'left':
        return 'تم المغادرة';
      default:
        return status;
    }
  }
}

// توحد شارات التفاصيل مع نظام بطاقات F1/F2/F3.
class _ResultChip extends StatelessWidget {
  const _ResultChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 16), const SizedBox(width: 6), Text(label)],
      ),
    );
  }
}
