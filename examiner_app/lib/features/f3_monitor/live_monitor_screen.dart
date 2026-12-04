import 'package:flutter/material.dart';

import '../../models/attempt.dart';
import '../../services/monitor_service.dart';
import '../../services/services.dart';

// تعرض شاشة الممتحن المحاولات النشطة والمنتهية عبر MonitorService فقط.
class LiveMonitorScreen extends StatefulWidget {
  const LiveMonitorScreen({super.key});

  @override
  State<LiveMonitorScreen> createState() => _LiveMonitorScreenState();
}

class _LiveMonitorScreenState extends State<LiveMonitorScreen>
    with SingleTickerProviderStateMixin {
  // يربط الواجهة بسجل المحاولات المزيف دون استدعاء SDK مباشرة.
  final MonitorService _monitor = Services.monitor;
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    // يفصل مؤشرات النشطة والمنتهية في تبويبين بوضوح بصري.
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    // يلغي TabController عند تفكيك الشاشة لتجنب تبقى AnimationController.
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: theme.colorScheme.surfaceContainerLowest,
        appBar: AppBar(
          toolbarHeight: 88,
          title: const Row(
            children: [
              Icon(Icons.monitor_heart_rounded),
              SizedBox(width: 10),
              Text('مراقبة الامتحانات'),
            ],
          ),
          bottom: TabBar(
            controller: _tabs,
            tabs: const [
              Tab(text: 'محاولات نشطة'),
              Tab(text: 'محاولات منتهية'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabs,
          children: [
            _ActiveAttempts(monitor: _monitor),
            _FinishedAttempts(monitor: _monitor),
          ],
        ),
      ),
    );
  }
}

// تستقبل المحاولات النشطة وتعرض تقدم الإجابة والوقت منذ البدء.
class _ActiveAttempts extends StatefulWidget {
  const _ActiveAttempts({required this.monitor});
  final MonitorService monitor;

  @override
  State<_ActiveAttempts> createState() => _ActiveAttemptsState();
}

class _ActiveAttemptsState extends State<_ActiveAttempts> {
  int _retryToken = 0;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Attempt>>(
      key: ValueKey(_retryToken),
      stream: widget.monitor.watchActiveAttempts(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _F3Status(
            icon: Icons.error_outline,
            title: 'تعذر تحميل النشطة',
            message: '${snapshot.error}',
            actionLabel: 'إعادة المحاولة',
            onAction: () => setState(() => _retryToken++),
          );
        }
        final attempts = snapshot.data ?? const <Attempt>[];
        if (attempts.isEmpty) {
          return const _F3Status(
            icon: Icons.groups_2_outlined,
            title: 'لا توجد محاولات نشطة',
            message: 'ستظهر المحاولات هنا فور بدء المرشحين الامتحان.',
          );
        }
        return _AttemptList(
          attempts: attempts,
          active: true,
          monitor: widget.monitor,
        );
      },
    );
  }
}

// تعرض النتائج المنتهية وترفع إمكانية مراجعة حالة الإشعار لكل محاولة.
class _FinishedAttempts extends StatefulWidget {
  const _FinishedAttempts({required this.monitor});
  final MonitorService monitor;

  @override
  State<_FinishedAttempts> createState() => _FinishedAttemptsState();
}

class _FinishedAttemptsState extends State<_FinishedAttempts> {
  int _retryToken = 0;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Attempt>>(
      key: ValueKey(_retryToken),
      stream: widget.monitor.watchFinishedAttempts(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _F3Status(
            icon: Icons.error_outline,
            title: 'تعذر تحميل النتائج',
            message: '${snapshot.error}',
            actionLabel: 'إعادة المحاولة',
            onAction: () => setState(() => _retryToken++),
          );
        }
        final attempts = snapshot.data ?? const <Attempt>[];
        if (attempts.isEmpty) {
          return const _F3Status(
            icon: Icons.fact_check_outlined,
            title: 'لا توجد نتائج منتهية',
            message: 'ستظهر محاولات المرشحين المكتملة هنا.',
          );
        }
        return _AttemptList(
          attempts: attempts,
          active: false,
          monitor: widget.monitor,
        );
      },
    );
  }
}

// تبني قائمة مركزة بحد أقصى واسع وبطاقات قابلة للمسح بوضوح.
class _AttemptList extends StatelessWidget {
  const _AttemptList({
    required this.attempts,
    required this.active,
    required this.monitor,
  });
  final List<Attempt> attempts;
  final bool active;
  final MonitorService monitor;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 760;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(
                isWide ? 24 : 16,
                16,
                isWide ? 24 : 16,
                32,
              ),
              itemCount: attempts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final attempt = attempts[index];
                return _AttemptCard(
                  attempt: attempt,
                  active: active,
                  monitor: monitor,
                );
              },
            ),
          ),
        );
      },
    );
  }
}

// تعرض بطاقة المحاولة اسم المرشح والامتحان والتقدم والنتيجة المتاحة.
class _AttemptCard extends StatelessWidget {
  const _AttemptCard({
    required this.attempt,
    required this.active,
    required this.monitor,
  });
  final Attempt attempt;
  final bool active;
  final MonitorService monitor;

  Future<void> _markNotified(BuildContext context) async {
    // يمنع استخدام context بعد await ويعطي المستخدم نتيجة الإجراء.
    await monitor.markNotified(attempt.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('تم تعليم النتيجة كمبلغة'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = attempt.total == 0
        ? 0.0
        : attempt.answeredCount / attempt.total;
    final statusText = active ? 'نشطة' : _statusLabel(attempt.status);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: .06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  attempt.candidateName.isEmpty
                      ? '?'
                      : attempt.candidateName.substring(0, 1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      attempt.candidateName.isEmpty
                          ? 'مرشح غير مسمى'
                          : attempt.candidateName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      attempt.examTitle.isEmpty
                          ? 'امتحان ${attempt.examId}'
                          : attempt.examTitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: active
                      ? theme.colorScheme.tertiaryContainer
                      : theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusText,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _F3Chip(
                icon: Icons.help_outline,
                label: '${attempt.answeredCount}/${attempt.total} إجابة',
              ),
              if (active)
                _F3Chip(
                  icon: Icons.radio_button_checked_outlined,
                  label: attempt.total > 0
                      ? 'السؤال ${attempt.currentIndex + 1}/${attempt.total}'
                      : 'السؤال الحالي غير متاح',
                ),
              if (!active)
                _F3Chip(
                  icon: Icons.grade_outlined,
                  label: '${attempt.score}/${attempt.total}',
                ),
              if (attempt.timeTakenSeconds > 0)
                _F3Chip(
                  icon: Icons.timer_outlined,
                  label: _formatDuration(attempt.timeTakenSeconds),
                ),
            ],
          ),
          if (active) ...[
            const SizedBox(height: 10),
            Text(
              'الإجابات الحالية',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            // يعرض فهرس الخيار المحفوظ فقط دون افتراض نص السؤال أو خياراته.
            if (attempt.answers.every((answer) => answer == -1))
              Text(
                'لا توجد إجابات مسجلة بعد',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var index = 0; index < attempt.answers.length; index++)
                    if (attempt.answers[index] != -1)
                      _F3Chip(
                        icon: Icons.check_circle_outline,
                        label:
                            'س${index + 1}: خيار ${attempt.answers[index] + 1}',
                      ),
                ],
              ),
          ],
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: active ? progress : 1,
              minHeight: 8,
            ),
          ),
          if (!active) ...[
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: OutlinedButton.icon(
                onPressed: attempt.notified
                    ? null
                    : () => _markNotified(context),
                icon: Icon(
                  attempt.notified
                      ? Icons.notifications_off_outlined
                      : Icons.notifications_active_outlined,
                ),
                label: Text(attempt.notified ? 'مبلغ' : 'تعليم كمبلغ'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // يحول حالة المحاولة إلى تسمية عربية مدعومة بالحقول الموجودة.
  String _statusLabel(String status) {
    switch (status) {
      case 'finished':
        return 'مكتمل';
      case 'timeout':
        return 'انتهى الوقت';
      case 'left':
        return 'غادر الامتحان';
      default:
        return status;
    }
  }

  // يعرض وقت المحاولة بصيغة دقائق وثواني من حقل timeTakenSeconds.
  String _formatDuration(int seconds) {
    final duration = Duration(seconds: seconds);
    return '${duration.inMinutes} د ${duration.inSeconds.remainder(60)} ث';
  }
}

// توحد شارات المراقبة لتكون قابلة للقراءة على الجوال والويب.
class _F3Chip extends StatelessWidget {
  const _F3Chip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 15), const SizedBox(width: 5), Text(label)],
      ),
    );
  }
}

// يوحد حالات Loading والفراغ والخطأ في شاشة المراقبة.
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
