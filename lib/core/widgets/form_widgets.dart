import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Places children side by side on wide screens and stacks them on narrow ones.
class FormRow extends StatelessWidget {
  final List<Widget> children;
  final double gap;
  final double breakpoint;

  const FormRow(
      {super.key,
      required this.children,
      this.gap = 16,
      this.breakpoint = 480});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth >= breakpoint) {
        final row = <Widget>[];
        for (var i = 0; i < children.length; i++) {
          if (i > 0) row.add(SizedBox(width: gap));
          row.add(Expanded(child: children[i]));
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: row);
      }
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
    });
  }
}

/// Checkbox with a text label.
class LabeledCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget label;
  final bool compact;

  const LabeledCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => onChanged(!value),
      child: Row(
        children: [
          SizedBox(
            width: compact ? 18 : 24,
            height: compact ? 18 : 24,
            child: Checkbox(
              value: value,
              activeColor: AppColors.accentOf(context),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5)),
              onChanged: (v) => onChanged(v ?? false),
            ),
          ),
          SizedBox(width: compact ? 6 : 10),
          Flexible(child: label),
        ],
      ),
    );
  }
}

/// Switch row with a title and description (notification settings).
class SettingSwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const SettingSwitchTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
          color: AppColors.fieldOf(context),
          borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimaryOf(context))),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondaryOf(context))),
              ],
            ),
          ),
          Switch(
              value: value,
              onChanged: onChanged,
              activeTrackColor: AppColors.accentOf(context)),
        ],
      ),
    );
  }
}

/// Styled dropdown that matches [AppTextField].
class AppDropdown extends StatelessWidget {
  final IconData? icon;
  final String label;
  final String value;
  final List<String> options;
  final String Function(String)? labelBuilder;
  final ValueChanged<String> onChanged;

  const AppDropdown({
    super.key,
    this.icon,
    required this.label,
    required this.value,
    required this.options,
    this.labelBuilder,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final fieldFill = AppColors.fieldOf(context);
    final surface = AppColors.surfaceOf(context);
    final safeValue = options.contains(value) ? value : options.first;
    final displaySignature = options
        .map((o) => labelBuilder?.call(o) ?? o)
        .join('|');

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textPrimary)),
          const SizedBox(height: 8),
          DropdownMenu<String>(
            key: ValueKey('${label}_${safeValue}_$displaySignature'),
            initialSelection: safeValue,
            expandedInsets: EdgeInsets.zero,
            leadingIcon: icon == null
                ? null
                : Icon(icon, size: 20, color: textSecondary),
            trailingIcon: Icon(Icons.keyboard_arrow_down_rounded,
                color: textSecondary),
            textStyle: TextStyle(fontSize: 14, color: textPrimary),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: fieldFill,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: AppColors.isDark(context)
                    ? const BorderSide(color: AppColors.borderDark)
                    : BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    BorderSide(color: AppColors.accentOf(context), width: 1.5),
              ),
            ),
            menuStyle: MenuStyle(
              backgroundColor: WidgetStatePropertyAll<Color>(surface),
              elevation: const WidgetStatePropertyAll<double>(8),
              shape: WidgetStatePropertyAll<RoundedRectangleBorder>(
                RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              padding: const WidgetStatePropertyAll<EdgeInsets>(
                EdgeInsets.symmetric(vertical: 6),
              ),
            ),
            dropdownMenuEntries: options
                .map((option) => DropdownMenuEntry<String>(
                      value: option,
                      label: labelBuilder?.call(option) ?? option,
                    ))
                .toList(),
            onSelected: (selected) {
              if (selected != null) onChanged(selected);
            },
          ),
        ],
      ),
    );
  }
}

/// Segmented selector (Світла / Темна / Авто).
class SegmentedSelector extends StatelessWidget {
  final String label;
  final List<String> options;
  final List<IconData> icons;
  final int selected;
  final ValueChanged<int> onChanged;

  const SegmentedSelector({
    super.key,
    required this.label,
    required this.options,
    required this.icons,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.surfaceOf(context);
    final accent = AppColors.accentOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimaryOf(context))),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
                color: AppColors.fieldOf(context),
                borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: List.generate(options.length, (i) {
                final active = i == selected;
                return Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => onChanged(i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 10),
                      decoration: BoxDecoration(
                        color: active ? surface : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                        boxShadow: active
                            ? const [
                                BoxShadow(
                                    color: Color(0x1F000000), blurRadius: 6)
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(icons[i],
                              size: 16,
                              color: active ? accent : textSecondary),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(options[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: active ? accent : textSecondary)),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// Page heading used at the top of shell screens.
class PageTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  const PageTitle({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimaryOf(context))),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!,
                style: TextStyle(
                    fontSize: 14, color: AppColors.textSecondaryOf(context))),
          ],
        ],
      ),
    );
  }
}
