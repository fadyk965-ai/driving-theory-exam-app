import 'dart:convert';

import 'package:flutter/material.dart';

import '../../models/category.dart';
import '../../services/category_service.dart';
import '../../services/services.dart';

// تُعرّف هذه الشاشة واجهة تصفح الفئات للمرشح دون الاعتماد على واجهات الشبكة.
class CategoryBrowsingScreen extends StatefulWidget {
  const CategoryBrowsingScreen({super.key, this.onCategorySelected});

  final ValueChanged<Category>? onCategorySelected;

  @override
  State<CategoryBrowsingScreen> createState() => _CategoryBrowsingScreenState();
}

class _CategoryBrowsingScreenState extends State<CategoryBrowsingScreen> {
  // تُستبدل البيانات من خلال واجهة CategoryService فقط للحفاظ على الفصل المعماري.
  final CategoryService _categoryService = Services.categories;
  String? _selectedCategoryId;

  // يسجل الاختيار ويستدعي رابط F2 الاختياري دون فرض تنقل غير متاح حالياً.
  void _selectCategory(Category category) {
    setState(() => _selectedCategoryId = category.id);
    widget.onCategorySelected?.call(category);

    if (widget.onCategorySelected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('تم اختيار فئة: ${category.name}'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // يطبّق اتجاه الصفحة العربية ويحافظ على استقرار الألوان عبر الوضعين الفاتح والداكن.
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: theme.colorScheme.surfaceContainerLowest,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(96),
          child: StreamBuilder<List<Category>>(
            // يعاد حساب شارة العدد مع كل تحديث صادر من خدمة الفئات.
            stream: _categoryService.watchCategories(),
            builder: (context, snapshot) {
              final count = snapshot.data?.length ?? 0;
              return _F1AppBar(
                title: 'اختر فئة الامتحان',
                subtitle: 'ابدأ رحلتك التدريبية',
                countLabel: '$count فئات',
                icon: Icons.school_rounded,
              );
            },
          ),
        ),
        body: StreamBuilder<List<Category>>(
          // المصدر الوحيد للقائمة هو خدمة الفئات المزيفة المحددة في Services.
          stream: _categoryService.watchCategories(),
          builder: (context, snapshot) {
            // تبقى حالة التحميل ظاهرة حتى وصول أول تحديث حقيقي.
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const _LoadingView();
            }

            // تعرض حالة الخطأ تجربة إعادة محاولة واضحة دون كشف تفاصيل SDK.
            if (snapshot.hasError) {
              return _StatusView(
                icon: Icons.cloud_off_rounded,
                title: 'تعذر تحميل الفئات',
                message: 'تحقق من الاتصال وحاول عرض الفئات مجدداً.',
                actionLabel: 'إعادة المحاولة',
                onAction: () => setState(() {}),
              );
            }

            final categories = snapshot.data ?? const <Category>[];

            // تحل حالة الفراغ محل قائمة فارغة وتوضح الخطوة التالية للمرشح.
            if (categories.isEmpty) {
              return const _StatusView(
                icon: Icons.category_rounded,
                title: 'لا توجد فئات متاحة',
                message: 'ستظهر الفئات هنا فور إضافتها من تطبيق الممتحن.',
              );
            }

            // يحدد التخطيط المرن عرض بطاقتين للشاشات الواسعة وبطاقة للشاشات الصغيرة.
            return LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 760 ? 2 : 1;
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                      itemCount: categories.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        mainAxisExtent: 132,
                      ),
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        final isSelected = category.id == _selectedCategoryId;
                        return _CandidateCategoryCard(
                          category: category,
                          isSelected: isSelected,
                          onTap: () => _selectCategory(category),
                        );
                      },
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// يبني شريط عنوان موحداً مع شارة العدد لتحسين التسلسل البصري.
class _F1AppBar extends StatelessWidget {
  const _F1AppBar({
    required this.title,
    required this.subtitle,
    required this.countLabel,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final String countLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppBar(
      toolbarHeight: 96,
      elevation: 0,
      scrolledUnderElevation: 1,
      backgroundColor: theme.colorScheme.surface,
      surfaceTintColor: theme.colorScheme.primaryContainer,
      titleSpacing: 20,
      title: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.primaryContainer,
                ],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: theme.colorScheme.onPrimary, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              countLabel,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// تعرض البطاقة صوراً حقيقية إن وجدت وتبدلها بصورة أيقونة مميزة عند عدم توفرها.
class _CategoryThumbnail extends StatelessWidget {
  const _CategoryThumbnail({required this.category, this.selected = false});

  final Category category;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final image = category.imageBase64;

    Widget fallback() => Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.primaryContainer,
            theme.colorScheme.secondaryContainer,
          ],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        Icons.traffic_rounded,
        size: 34,
        color: theme.colorScheme.primary,
      ),
    );

    Widget imageWidget;
    if (image.isEmpty) {
      imageWidget = fallback();
    } else if (image.startsWith('http')) {
      imageWidget = Image.network(
        image,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback(),
      );
    } else {
      try {
        final normalized = image.contains(',') ? image.split(',').last : image;
        imageWidget = Image.memory(
          base64Decode(normalized),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback(),
        );
      } catch (_) {
        imageWidget = fallback();
      }
    }

    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: imageWidget,
    );
  }
}

// تبني بطاقة مرشح منتجة بتحديد بصري وبيانات حالة واضحة.
class _CandidateCategoryCard extends StatelessWidget {
  const _CandidateCategoryCard({
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  final Category category;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: isSelected
          ? theme.colorScheme.primaryContainer.withValues(alpha: .42)
          : theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
              width: isSelected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: theme.shadowColor.withValues(alpha: .06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              _CategoryThumbnail(category: category, selected: isSelected),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_outline, size: 14),
                          SizedBox(width: 5),
                          Text('متاحة للامتحان'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isSelected
                    ? Icons.check_circle_rounded
                    : Icons.arrow_forward_ios_rounded,
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline,
                size: isSelected ? 26 : 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// يعرض مؤشر تحميل متمركزاً يمنع القفز البصري قبل وصول البيانات.
class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

// يوحد حالة الخطأ والفراغ بتجربة دعائية قابلة لإعادة المحاولة عند الحاجة.
class _StatusView extends StatelessWidget {
  const _StatusView({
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
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer.withValues(
                    alpha: .55,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 42, color: theme.colorScheme.error),
              ),
              const SizedBox(height: 20),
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
                const SizedBox(height: 20),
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
