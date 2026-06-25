import 'package:flutter/material.dart';

/// Modelo para definir un paso del tour
class TourStep {
  const TourStep({
    required this.title,
    required this.description,
    required this.icon,
    this.image,
  });

  final String title;
  final String description;
  final IconData icon;
  final String? image;
}

/// Widget para mostrar un tour guiado de la aplicación
class AppTourDialog extends StatefulWidget {
  const AppTourDialog({
    super.key,
    required this.steps,
    required this.onComplete,
  });

  final List<TourStep> steps;
  final VoidCallback onComplete;

  @override
  State<AppTourDialog> createState() => _AppTourDialogState();
}

class _AppTourDialogState extends State<AppTourDialog>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _animationController;
  int _currentStep = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentStep);
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _animationController.forward();
  }

  void _nextStep() {
    if (_currentStep < widget.steps.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      widget.onComplete();
      Navigator.of(context).pop();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false, // Prevenir cerrar con back button
      child: Dialog.fullscreen(
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                // Progress indicator
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tour de Tiendala',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        '${_currentStep + 1}/${widget.steps.length}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                // Progress bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: LinearProgressIndicator(
                    value: (_currentStep + 1) / widget.steps.length,
                    minHeight: 4,
                  ),
                ),
                // PageView with steps
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (index) {
                      setState(() => _currentStep = index);
                      _animationController.reset();
                      _animationController.forward();
                    },
                    itemCount: widget.steps.length,
                    itemBuilder: (context, index) {
                      final step = widget.steps[index];
                      return ScaleTransition(
                        scale: Tween<double>(begin: 0.9, end: 1).animate(
                          CurvedAnimation(
                            parent: _animationController,
                            curve: Curves.easeOut,
                          ),
                        ),
                        child: _StepContent(step: step),
                      );
                    },
                  ),
                ),
                // Navigation buttons
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: _currentStep > 0 ? _previousStep : null,
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Atrás'),
                      ),
                      TextButton(
                        onPressed: () {
                          widget.onComplete();
                          Navigator.of(context).pop();
                        },
                        child: const Text('Saltar tour'),
                      ),
                      FilledButton.icon(
                        onPressed: _nextStep,
                        icon: Icon(
                          _currentStep == widget.steps.length - 1
                              ? Icons.check
                              : Icons.arrow_forward,
                        ),
                        label: Text(
                          _currentStep == widget.steps.length - 1
                              ? 'Finalizar'
                              : 'Siguiente',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }
}

class _StepContent extends StatelessWidget {
  const _StepContent({required this.step});

  final TourStep step;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              step.icon,
              size: 50,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 32),
          Text(
            step.title,
            style: Theme.of(context).textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            step.description,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  height: 1.5,
                ),
            textAlign: TextAlign.center,
          ),
          if (step.image != null) ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: Image.asset(
                step.image!,
                height: 200,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Widget para mostrar tooltips informativos
class InfoTooltip extends StatelessWidget {
  const InfoTooltip({
    super.key,
    required this.message,
    required this.child,
    this.position = TooltipPosition.bottom,
  });

  final String message;
  final Widget child;
  final TooltipPosition position;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: message,
      showDuration: const Duration(seconds: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      textStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.white,
          ),
      child: child,
    );
  }
}

enum TooltipPosition { top, bottom, left, right }
