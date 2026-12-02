import 'package:material_ui/material_ui.dart';

class AppProgressBar extends StatelessWidget {
  final int totalSteps;
  final int currentStep; // 0-indexed

  const AppProgressBar({
    super.key,
    required this.totalSteps,
    required this.currentStep,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.max,
      children: List.generate(totalSteps, (index) {
        final isCompletedOrCurrent = index <= currentStep;
        return Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            margin: EdgeInsetsDirectional.only(
              end: index == totalSteps - 1 ? 0 : 8.0,
            ),
            height: 4,
            decoration: BoxDecoration(
              color: isCompletedOrCurrent
                  ? theme.colorScheme.primary
                  : theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
      }),
    );
  }
}
