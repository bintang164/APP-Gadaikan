import 'package:material_ui/material_ui.dart';

import '../../../core/models/gadaikan_models.dart';
import '../../../core/state/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/state_views.dart';
import 'outlets_screen.dart';

/// Ikon kategori agar chip dan kartu FAQ memakai bahasa visual yang sama.
IconData _categoryIcon(String category) {
  return switch (category) {
    'Pengajuan Gadai' => Icons.assignment_outlined,
    'Status Pengajuan' => Icons.pending_actions_rounded,
    'Akun dan Profil' => Icons.person_outline_rounded,
    'Keamanan dan Privasi' => Icons.shield_outlined,
    'Umum' => Icons.info_outline_rounded,
    _ => Icons.grid_view_rounded,
  };
}

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  static const String routeName = '/faq';

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  static const List<String> _categories = <String>[
    'Semua',
    'Umum',
    'Pengajuan Gadai',
    'Status Pengajuan',
    'Akun dan Profil',
    'Keamanan dan Privasi',
  ];

  final TextEditingController _searchController = TextEditingController();
  bool _initialized = false;
  String _query = '';
  String _selectedCategory = 'Semua';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final AppState state = AppStateScope.of(context);
      state.loadFaqs();
      if (state.outlets.isEmpty) {
        state.loadInfoData();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final AppState state = AppStateScope.of(context);
    await Future.wait<void>(<Future<void>>[
      state.loadFaqs(),
      state.loadInfoData(),
    ]);
  }

  void _resetSearch() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategory = 'Semua';
    });
  }

  List<FaqItem> _filteredFaqs(List<FaqItem> faqs) {
    final String query = _query.trim().toLowerCase();
    return faqs.where((FaqItem faq) {
      final bool matchesCategory =
          _selectedCategory == 'Semua' || faq.category == _selectedCategory;
      final bool matchesQuery =
          query.isEmpty ||
          faq.question.toLowerCase().contains(query) ||
          faq.answer.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  Future<void> _openContactSheet(AppState state) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetContext) {
        return AnimatedBuilder(
          animation: state,
          builder: (BuildContext context, Widget? _) {
            final List<OutletInfo> outlets = state.outlets;
            final OutletInfo? outlet = outlets.isEmpty ? null : outlets.first;
            final String message = outlet == null
                ? (state.isLoadingInfo
                      ? 'Memuat informasi kontak outlet...'
                      : 'Informasi kontak outlet belum tersedia. Silakan buka daftar outlet untuk mencoba lagi.')
                : 'Hubungi outlet Gadaikan berikut untuk bantuan lebih lanjut.';

            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  0,
                  AppSpacing.screenHorizontal,
                  AppSpacing.lg,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Hubungi Kami', style: AppTextStyles.sectionHeading),
                    const SizedBox(height: 6),
                    Text(message, style: AppTextStyles.bodySecondary),
                    if (outlet != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.cardRadius,
                          ),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.12),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(outlet.name, style: AppTextStyles.cardTitle),
                            const SizedBox(height: AppSpacing.sm),
                            _ContactRow(
                              icon: Icons.place_outlined,
                              text: outlet.address,
                            ),
                            const SizedBox(height: 6),
                            _ContactRow(
                              icon: Icons.phone_outlined,
                              text: outlet.phone.isEmpty
                                  ? 'Nomor telepon belum tersedia'
                                  : outlet.phone,
                            ),
                            const SizedBox(height: 6),
                            _ContactRow(
                              icon: Icons.schedule_outlined,
                              text: outlet.hours,
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (state.isLoadingInfo && outlet == null)
                      const Padding(
                        padding: EdgeInsets.only(top: AppSpacing.md),
                        child: LinearProgressIndicator(minHeight: 3),
                      ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            child: const Text('Tutup'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm + 4),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              Navigator.of(context)
                                  .pushNamed(OutletsScreen.routeName);
                            },
                            child: const Text('Lihat Outlet'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final List<FaqItem> faqs = state.faqs;
    final List<FaqItem> filteredFaqs = _filteredFaqs(faqs);
    final bool hasDemoContent = faqs.any((FaqItem faq) => faq.isDemo);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pusat Bantuan & FAQ'),
        actions: <Widget>[
          IconButton(
            onPressed: _refresh,
            tooltip: 'Muat ulang FAQ',
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
          ),
        ],
      ),
      body: SafeArea(
        child: state.isLoadingFaqs && faqs.isEmpty
            ? const LoadingView(message: 'Memuat bantuan...')
            : state.faqError != null && faqs.isEmpty
            ? ErrorState(message: state.faqError!, onRetry: state.loadFaqs)
            : RefreshIndicator(
                onRefresh: _refresh,
                color: AppColors.primary,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenHorizontal,
                    vertical: AppSpacing.md,
                  ),
                  children: <Widget>[
                    const _HelpHero(),
                    if (hasDemoContent) ...<Widget>[
                      const SizedBox(height: AppSpacing.sm + 2),
                      const _DemoNotice(),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    _FaqSearchField(
                      controller: _searchController,
                      onChanged: (String value) {
                        setState(() => _query = value);
                      },
                      onClear: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm + 4),
                    SizedBox(
                      height: 42,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _categories.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(width: AppSpacing.sm),
                        itemBuilder: (BuildContext context, int index) {
                          final String category = _categories[index];
                          return _CategoryChip(
                            label: category,
                            icon: _categoryIcon(category),
                            selected: _selectedCategory == category,
                            onTap: () {
                              setState(() => _selectedCategory = category);
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md + 4),
                    if (faqs.isEmpty)
                      const _EmptyFaq()
                    else ...<Widget>[
                      Row(
                        children: <Widget>[
                          const Expanded(
                            child: Text(
                              'Daftar Pertanyaan',
                              style: AppTextStyles.sectionHeading,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.badgeRadius,
                              ),
                            ),
                            child: Text(
                              '${filteredFaqs.length}',
                              style: AppTextStyles.captionBold.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm + 2),
                      if (filteredFaqs.isEmpty)
                        _EmptySearch(onReset: _resetSearch)
                      else
                        for (final FaqItem faq in filteredFaqs)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm + 2,
                            ),
                            child: _FaqAccordionCard(faq: faq),
                          ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    _ContactSupportCard(onTap: () => _openContactSheet(state)),
                    const SizedBox(height: AppSpacing.lg),
                    const _FaqFooter(),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ),
              ),
      ),
    );
  }
}

class _HelpHero extends StatelessWidget {
  const _HelpHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.primarySoft, AppColors.infoSoft],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool showIllustration = constraints.maxWidth >= 260;
          return Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Butuh Bantuan Lebih Lanjut?',
                      style: AppTextStyles.pageHeading.copyWith(fontSize: 19),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Kami siap membantu Anda. Temukan jawaban atas '
                      'pertanyaan umum atau hubungi tim kami jika membutuhkan '
                      'bantuan lebih lanjut.',
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (showIllustration) ...<Widget>[
                const SizedBox(width: AppSpacing.md),
                const _SupportIllustration(),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SupportIllustration extends StatelessWidget {
  const _SupportIllustration();

  Widget _bubble(IconData icon, Color color) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(icon, size: 14, color: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 90,
      height: 96,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: <Widget>[
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              shape: BoxShape.circle,
            ),
          ),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.28),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.support_agent_rounded,
              color: Colors.white,
              size: 36,
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: _bubble(Icons.chat_bubble_rounded, AppColors.accentGold),
          ),
          Positioned(
            bottom: 4,
            left: 0,
            child: _bubble(Icons.verified_user_rounded, AppColors.info),
          ),
        ],
      ),
    );
  }
}

class _DemoNotice extends StatelessWidget {
  const _DemoNotice();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Icon(
          Icons.info_outline_rounded,
          size: 14,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Konten demo — bukan informasi layanan resmi.',
            style: AppTextStyles.caption,
          ),
        ),
      ],
    );
  }
}

class _FaqSearchField extends StatelessWidget {
  const _FaqSearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: AppTextStyles.body,
      decoration: InputDecoration(
        hintText: 'Cari pertanyaan...',
        hintStyle: AppTextStyles.bodySecondary,
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                onPressed: onClear,
                tooltip: 'Hapus pencarian',
                icon: const Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color foreground = selected ? Colors.white : AppColors.textSecondary;
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 16, color: foreground),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTextStyles.captionBold.copyWith(color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaqAccordionCard extends StatefulWidget {
  const _FaqAccordionCard({required this.faq});

  final FaqItem faq;

  @override
  State<_FaqAccordionCard> createState() => _FaqAccordionCardState();
}

class _FaqAccordionCardState extends State<_FaqAccordionCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final FaqItem faq = widget.faq;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _expanded
            ? AppColors.primarySoft.withValues(alpha: 0.55)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(
          color: _expanded
              ? AppColors.primary.withValues(alpha: 0.35)
              : AppColors.border,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                14,
                AppSpacing.sm + 4,
                14,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _expanded
                          ? AppColors.primary
                          : AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _categoryIcon(faq.category),
                      size: 17,
                      color: _expanded ? Colors.white : AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm + 4),
                  Expanded(
                    child: Text(faq.question, style: AppTextStyles.cardTitle),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: _expanded
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ClipRect(
            child: AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        0,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Divider(height: 1),
                          const SizedBox(height: AppSpacing.sm + 4),
                          if (faq.isDemo) ...<Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warningSoft,
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.badgeRadius,
                                ),
                              ),
                              child: const Text(
                                'Jawaban demo',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.warning,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          Text(faq.answer, style: AppTextStyles.bodySecondary),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySearch extends StatelessWidget {
  const _EmptySearch({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: <Widget>[
          const Icon(
            Icons.search_off_rounded,
            size: 40,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Text(
            'Pertanyaan tidak ditemukan',
            style: AppTextStyles.cardTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Coba kata kunci lain atau pilih kategori berbeda.',
            style: AppTextStyles.bodySecondary,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton.icon(
            onPressed: onReset,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Reset Pencarian'),
          ),
        ],
      ),
    );
  }
}

class _EmptyFaq extends StatelessWidget {
  const _EmptyFaq();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: <Widget>[
          const Icon(
            Icons.help_outline_rounded,
            size: 40,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Text(
            'Belum Ada FAQ',
            style: AppTextStyles.cardTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Belum ada pertanyaan dari backend. Silakan muat ulang halaman ini.',
            style: AppTextStyles.bodySecondary,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ContactSupportCard extends StatelessWidget {
  const _ContactSupportCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.primaryDark, AppColors.primary],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.headset_mic_rounded,
                  color: AppColors.accentGold,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              const Expanded(
                child: Text(
                  'Masih ada pertanyaan?',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Text(
            'Hubungi kami melalui fitur kontak untuk mendapatkan informasi '
            'lebih lanjut.',
            style: AppTextStyles.bodySecondary.copyWith(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onTap,
              icon: const Icon(Icons.call_outlined, size: 18),
              label: const Text('Hubungi Kami'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                elevation: 0,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: AppTextStyles.bodySecondary)),
      ],
    );
  }
}

class _FaqFooter extends StatelessWidget {
  const _FaqFooter();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Text(
          'Gadaikan v1.0',
          style: AppTextStyles.captionBold.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Solusi Gadai Digital dalam Satu Genggaman',
          style: AppTextStyles.caption,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
