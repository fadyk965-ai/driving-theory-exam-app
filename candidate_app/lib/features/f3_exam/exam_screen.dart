import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/attempt.dart';
import '../../models/exam.dart';
import '../../models/question.dart';
import '../../services/attempt_service.dart';
import '../../services/exam_service.dart';
import '../../services/services.dart';
import 'result_screen.dart';

// تنفذ هذه الشاشة الامتحان المختار وتفصل الواجهة تماماً عن Firebase والخدمات الخلفية.
class CandidateExamScreen extends StatefulWidget {
  const CandidateExamScreen({super.key, required this.exam});

  final Exam exam;

  @override
  State<CandidateExamScreen> createState() => _CandidateExamScreenState();
}

class _CandidateExamScreenState extends State<CandidateExamScreen> {
  // تحفظ واجهات الخدمة المزيفة المصدر الوحيد للامتحان والمحاولات والإجابات.
  final ExamService _exams = Services.exams;
  final AttemptService _attempts = Services.attempts;
  Timer? _timer;
  List<Question> _questions = const [];
  bool _loading = true;
  bool _submitting = false;
  // يمنع تشغيل انتهاء المهلة أو تنقل النتيجة أكثر من مرة لنفس المحاولة.
  bool _timeoutSubmitted = false;
  bool _resultNavigationStarted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // يبدأ تدفق المحاولة بعد تركيب الحالة حتى تتوفر mounted للتحقق اللاحق.
    _startAttempt();
  }

  @override
  void dispose() {
    // يلغي المؤقت قبل تفكيك العناصر لمنع setState بعد unmount.
    _timer?.cancel();
    super.dispose();
  }

  // ينشئ محاولة ويحمّل الأسئلة ويشغّل المؤقت بعد نجاح تدفق الخدمة.
  Future<void> _startAttempt() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final start = await _attempts.startAttempt(widget.exam.id);
      if (!mounted) return;

      if (start == StartResult.alreadyTaken) {
        setState(() {
          _loading = false;
          _error = 'سبق وتم إرسال محاولة لهذا الامتحان.';
        });
        return;
      }
      if (start == StartResult.full) {
        setState(() {
          _loading = false;
          _error = 'الامتحان مكتمل ولا يسمح بمرشحين إضافيين حالياً.';
        });
        return;
      }

      final questions = await _exams.getQuestions(widget.exam.id);
      if (!mounted) return;

      setState(() {
        _questions = questions;
        _loading = false;
      });
      _startTimer();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'تعذر بدء الامتحان: $error';
      });
    }
  }

  // يعيد بناء واجهة المؤقت كل ثانية دون بدء مؤقتات متعددة لنفس المحاولة.
  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
    });
  }

  // يحسب الوقت المتبقي من Attempt.startedAt ومدّة Exam.durationMinutes.
  Duration _remaining(Attempt attempt) {
    final elapsed = DateTime.now().difference(attempt.startedAt);
    final remaining = Duration(minutes: widget.exam.durationMinutes) - elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  // يحفظ اختيار المرشح ويطابق رقم السؤال الحالي مع رقم الخيار المحدد.
  Future<void> _selectAnswer(Attempt attempt, int optionIndex) async {
    if (_submitting || !attempt.isActive) return;
    await _attempts.saveAnswer(
      widget.exam.id,
      attempt.currentIndex,
      optionIndex,
    );
  }

  // ينقل المؤشر إلى سؤال جديد عبر الخدمة للحفاظ على التزامن مع Stream.
  Future<void> _changeQuestion(int index) async {
    if (_submitting || index < 0 || index >= _questions.length) return;
    try {
      await _attempts.setCurrentIndex(widget.exam.id, index);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر الانتقال إلى السؤال: $error')),
      );
    }
  }

  // يعرض تأكيداً قبل إرسال الإجابات ويمنع التنفيذ المتكرر.
  Future<void> _confirmSubmit(Attempt attempt) async {
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: const Icon(Icons.send_rounded, size: 42),
          title: const Text('إرسال الامتحان؟'),
          content: Text(
            'تمت الإجابة على ${attempt.answeredCount} من ${attempt.total} أسئلة.',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('مراجعة الإجابات'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(dialogContext, true),
              icon: const Icon(Icons.send_rounded),
              label: const Text('إرسال نهائي'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    await _submitAttempt(false);
  }

  // ينهي المحاولة ويستبدل الشاشة بنتيجة تعاد من AttemptService.
  Future<void> _submitAttempt(bool timedOut) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final result = timedOut
          ? await _attempts.timeoutAttempt(widget.exam.id)
          : await _attempts.finishAttempt(widget.exam.id);
      if (!mounted) return;

      _timer?.cancel();
      final navigator = Navigator.of(context);
      // يحمل محاولة النهاية لعرض الإجابات والمستغرق والحالة من الحقول الحقيقية.
      final completedAttempt = await _attempts
          .watchMyAttempt(widget.exam.id)
          .first;
      if (!mounted) return;
      await navigator.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => CandidateResultScreen(
            exam: widget.exam,
            result: result,
            attempt: completedAttempt,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('تعذر إرسال الامتحان: $error')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // يسجل المغادرة بصفر قبل الخروج؛ المحاولة المسجلة تمنع إعادة البدء.
  Future<bool> _confirmLeave() async {
    if (!mounted) return false;
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('مغادرة الامتحان؟'),
          content: const Text(
            'تأكيد المغادرة ينهي المحاولة بصفر نهائيًا، ولا يمكنك إعادة هذا الامتحان.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('البقاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('مغادرة'),
            ),
          ],
        ),
      ),
    );

    if (leave != true || !mounted) return false;
    await _attempts.leaveAttempt(widget.exam.id);
    if (!mounted) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('بدء الامتحان')),
        body: _F3Status(
          icon: Icons.error_outline_rounded,
          title: 'تعذر بدء الامتحان',
          message: _error!,
          actionLabel: 'إعادة المحاولة',
          onAction: _startAttempt,
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        // يحفظ Navigator قبل الانتظار ويستخدمه فقط بعد فحص mounted للحماية من التفكيك.
        final navigator = Navigator.of(context);
        final canLeave = await _confirmLeave();
        if (!mounted) return;
        if (canLeave) {
          navigator.pop();
        }
      },
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: theme.colorScheme.surfaceContainerLowest,
          appBar: AppBar(
            title: Text(widget.exam.title),
            actions: [
              StreamBuilder<Attempt?>(
                stream: _attempts.watchMyAttempt(widget.exam.id),
                builder: (context, snapshot) {
                  final attempt = snapshot.data;
                  if (attempt == null) return const SizedBox.shrink();
                  final remaining = _remaining(attempt);
                  final minutes = remaining.inMinutes.toString().padLeft(
                    2,
                    '0',
                  );
                  final seconds = remaining.inSeconds
                      .remainder(60)
                      .toString()
                      .padLeft(2, '0');

                  if (remaining == Duration.zero &&
                      attempt.isActive &&
                      !_submitting &&
                      !_timeoutSubmitted) {
                    // يثبت طلب Timeout قبل انتظار الخدمة ويمنع إنشاء طلبات متكررة من كل rebuild.
                    _timeoutSubmitted = true;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _submitAttempt(true);
                    });
                  }

                  return Container(
                    margin: const EdgeInsetsDirectional.only(end: 16),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.timer_outlined, size: 16),
                        const SizedBox(width: 5),
                        Text(
                          '$minutes:$seconds',
                          style: theme.textTheme.labelLarge,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          body: StreamBuilder<Attempt?>(
            stream: _attempts.watchMyAttempt(widget.exam.id),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return _F3Status(
                  icon: Icons.error_outline,
                  title: 'تعذر تحميل المحاولة',
                  message: '${snapshot.error}',
                  actionLabel: 'إعادة المحاولة',
                  onAction: _startAttempt,
                );
              }

              final attempt = snapshot.data;
              if (attempt == null) {
                return const _F3Status(
                  icon: Icons.assignment_outlined,
                  title: 'المحاولة غير متاحة',
                  message: 'لم يتم العثور على محاولة نشطة لهذا الامتحان.',
                );
              }

              if (!attempt.isActive && !_resultNavigationStarted) {
                // يحمي التنقل النهائي من الإعادة عند كل بث جديد للمحاولة.
                _resultNavigationStarted = true;
                // يحترم إخفاء الدرجة المعلن في بيانات الامتحان.
                final result = AttemptResult(
                  score: attempt.score,
                  total: attempt.total,
                  showFinalScore: widget.exam.showFinalScore,
                  status: attempt.status,
                );
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => CandidateResultScreen(
                        exam: widget.exam,
                        result: result,
                      ),
                    ),
                  );
                });
              }

              if (_questions.isEmpty) {
                return const _F3Status(
                  icon: Icons.quiz_outlined,
                  title: 'لا توجد أسئلة',
                  message: 'لا تتوفر أسئلة لهذا الامتحان حالياً.',
                );
              }

              final index = attempt.currentIndex.clamp(
                0,
                _questions.length - 1,
              );
              final question = _questions[index];
              final progress = (index + 1) / _questions.length;

              return LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 760;
                  final horizontalPadding = isWide ? 24.0 : 16.0;
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: Column(
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              16,
                              horizontalPadding,
                              8,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: progress,
                                      minHeight: 8,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'السؤال ${index + 1} من ${_questions.length}',
                                  style: theme.textTheme.labelLarge,
                                ),
                              ],
                            ),
                          ),
                          // تتيح شبكة الأرقام القفز المباشر دون تعديل الإجابات أو المؤقت.
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: horizontalPadding,
                            ),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              alignment: WrapAlignment.center,
                              children: List.generate(_questions.length, (
                                questionIndex,
                              ) {
                                final current = questionIndex == index;
                                final answered =
                                    attempt.answers.length > questionIndex &&
                                    attempt.answers[questionIndex] != -1;
                                return Tooltip(
                                  message: 'السؤال ${questionIndex + 1}',
                                  child: InkWell(
                                    onTap: _submitting
                                        ? null
                                        : () => _changeQuestion(questionIndex),
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: current
                                            ? theme.colorScheme.primary
                                            : answered
                                            ? theme.colorScheme.primaryContainer
                                            : theme.colorScheme.surface,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: current
                                              ? theme.colorScheme.primary
                                              : theme
                                                    .colorScheme
                                                    .outlineVariant,
                                        ),
                                      ),
                                      child: Text(
                                        '${questionIndex + 1}',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: current
                                                  ? theme.colorScheme.onPrimary
                                                  : null,
                                            ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                          Expanded(
                            child: SingleChildScrollView(
                              padding: EdgeInsets.fromLTRB(
                                horizontalPadding,
                                12,
                                horizontalPadding,
                                16,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: theme.colorScheme.outlineVariant,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      question.text,
                                      style: theme.textTheme.headlineSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const SizedBox(height: 18),
                                    ...List.generate(question.options.length, (
                                      optionIndex,
                                    ) {
                                      final selected =
                                          attempt.answers.length > index &&
                                          attempt.answers[index] == optionIndex;
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 10,
                                        ),
                                        child: InkWell(
                                          onTap: _submitting
                                              ? null
                                              : () => _selectAnswer(
                                                  attempt,
                                                  optionIndex,
                                                ),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 14,
                                            ),
                                            decoration: BoxDecoration(
                                              color: selected
                                                  ? theme
                                                        .colorScheme
                                                        .primaryContainer
                                                        .withValues(alpha: .55)
                                                  : theme
                                                        .colorScheme
                                                        .surfaceContainerLow,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                color: selected
                                                    ? theme.colorScheme.primary
                                                    : theme
                                                          .colorScheme
                                                          .outlineVariant,
                                                width: selected ? 1.5 : 1,
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: 32,
                                                  height: 32,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: selected
                                                        ? theme
                                                              .colorScheme
                                                              .primary
                                                        : theme
                                                              .colorScheme
                                                              .surface,
                                                  ),
                                                  child: selected
                                                      ? Icon(
                                                          Icons.check,
                                                          size: 18,
                                                          color: theme
                                                              .colorScheme
                                                              .onPrimary,
                                                        )
                                                      : null,
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Text(
                                                    question
                                                        .options[optionIndex],
                                                    style: theme
                                                        .textTheme
                                                        .bodyLarge,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              8,
                              horizontalPadding,
                              20,
                            ),
                            child: Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: index == 0 || _submitting
                                      ? null
                                      : () => _changeQuestion(index - 1),
                                  icon: const Icon(Icons.arrow_forward_rounded),
                                  label: const Text('السابق'),
                                ),
                                const Spacer(),
                                if (index < _questions.length - 1)
                                  FilledButton.icon(
                                    onPressed: _submitting
                                        ? null
                                        : () => _changeQuestion(index + 1),
                                    icon: const Icon(Icons.arrow_back_rounded),
                                    label: const Text('التالي'),
                                  )
                                else
                                  FilledButton.icon(
                                    onPressed: _submitting
                                        ? null
                                        : () => _confirmSubmit(attempt),
                                    icon: const Icon(Icons.send_rounded),
                                    label: const Text('إرسال الامتحان'),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

// توحد حالات Loading والفراغ والخطأ في تدفق الامتحان.
class _F3Status extends StatelessWidget {
  const _F3Status({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: .55,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 40, color: theme.colorScheme.primary),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
