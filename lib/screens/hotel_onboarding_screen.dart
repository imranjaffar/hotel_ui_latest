import 'package:flutter/material.dart';

class HotelOnboardingScreen extends StatefulWidget {
  const HotelOnboardingScreen({required this.onComplete, super.key});

  final Future<void> Function({required int initialTabIndex}) onComplete;

  @override
  State<HotelOnboardingScreen> createState() => _HotelOnboardingScreenState();
}

class _HotelOnboardingScreenState extends State<HotelOnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  static const _steps = [
    _OnboardingStep(
      icon: Icons.apartment_rounded,
      title: 'Welcome to Hotel Easy PMS',
      description:
          'Let’s get your property ready. This short tour shows where to add '
          'your hotel details, rooms, rates, and first reservations.',
      checklist: [
        'Set up the property profile',
        'Add room types and tariffs',
        'Start welcoming guests',
      ],
    ),
    _OnboardingStep(
      icon: Icons.tune_rounded,
      title: 'Set up your property',
      description:
          'Add the hotel name, address, GSTIN, and tax rules in Rates. These '
          'details are used on guest bills and property reports.',
      checklist: [
        'Review property details and GST slabs',
        'Add room categories and default rates',
        'Set wings and booking options',
      ],
    ),
    _OnboardingStep(
      icon: Icons.bed_rounded,
      title: 'Build your room inventory',
      description:
          'Add each physical room and assign its floor, wing, room type, '
          'nightly rate, and housekeeping status.',
      checklist: [
        'Create rooms with unique room numbers',
        'Set availability and housekeeping status',
        'Assign an attendant where applicable',
      ],
    ),
    _OnboardingStep(
      icon: Icons.how_to_reg_rounded,
      title: 'Welcome your first guests',
      description:
          'Create a reservation from Check-In. When your guest arrives, '
          'check them in and assign an available room.',
      checklist: [
        'Enter guest and booking details',
        'Choose a room category and stay length',
        'Complete check-in from the reservation',
      ],
    ),
    _OnboardingStep(
      icon: Icons.receipt_long_rounded,
      title: 'Keep every stay on track',
      description:
          'Post room and service charges in Billing, settle the folio, and '
          'review the shift activity in Reports.',
      checklist: [
        'Post charges and payments to the guest folio',
        'Settle the bill with the selected payment method',
        'Review reports at the end of your shift',
      ],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _goToPage(int page) async {
    await _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
    if (mounted) setState(() => _currentPage = page);
  }

  Future<void> _finish() => widget.onComplete(initialTabIndex: 3);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLastPage = _currentPage == _steps.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Card(
                elevation: 3,
                shadowColor: const Color(0x220B2730),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Image.asset(
                            'assets/branding/hotel_app_icon.png',
                            width: 44,
                            height: 44,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'HOTEL SETUP',
                              style: theme.textTheme.labelLarge?.copyWith(
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _finish,
                            child: const Text('Skip tour'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 390,
                        child: PageView.builder(
                          controller: _pageController,
                          itemCount: _steps.length,
                          onPageChanged: (page) =>
                              setState(() => _currentPage = page),
                          itemBuilder: (context, index) {
                            final step = _steps[index];
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 16,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 82,
                                    height: 82,
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary
                                          .withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      step.icon,
                                      size: 40,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  Text(
                                    step.title,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 10),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 520,
                                    ),
                                    child: Text(
                                      step.description,
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.bodyLarge
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                            height: 1.45,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  ...step.checklist.map(
                                    (item) => Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 5,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.check_circle_outline,
                                            size: 19,
                                            color: theme.colorScheme.primary,
                                          ),
                                          const SizedBox(width: 9),
                                          Flexible(
                                            child: Text(
                                              item,
                                              style: theme.textTheme.bodyMedium,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _steps.length,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: index == _currentPage ? 22 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: index == _currentPage
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outlineVariant,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          if (_currentPage > 0)
                            TextButton.icon(
                              onPressed: () => _goToPage(_currentPage - 1),
                              icon: const Icon(Icons.arrow_back),
                              label: const Text('Back'),
                            )
                          else
                            const SizedBox(width: 92),
                          const Spacer(),
                          FilledButton.icon(
                            onPressed: isLastPage
                                ? _finish
                                : () => _goToPage(_currentPage + 1),
                            icon: Icon(
                              isLastPage
                                  ? Icons.settings_outlined
                                  : Icons.arrow_forward,
                            ),
                            label: Text(
                              isLastPage ? 'Open property settings' : 'Next',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingStep {
  const _OnboardingStep({
    required this.icon,
    required this.title,
    required this.description,
    required this.checklist,
  });

  final IconData icon;
  final String title;
  final String description;
  final List<String> checklist;
}
