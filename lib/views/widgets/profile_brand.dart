import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../controllers/finance_controller.dart';
import 'prinvesta_logo.dart';

class ProfileBrand extends ConsumerWidget {
  const ProfileBrand({this.compact = false, super.key});
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final organization = ref
        .watch(financeControllerProvider)
        .value
        ?.settings
        .organization;
    if (organization == null || organization.logoBase64.isEmpty) {
      return compact
          ? const Center(child: PrinvestaMark(size: 40))
          : const PrinvestaLogo(markSize: 42, textSize: 21);
    }
    final image = Image.memory(
      base64Decode(organization.logoBase64),
      width: compact ? 40 : 50,
      height: compact ? 40 : 50,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const PrinvestaMark(size: 40),
    );
    return compact
        ? Center(child: image)
        : Row(
            children: [
              image,
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      organization.name.isEmpty
                          ? organization.kind.label
                          : organization.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                    const Text(
                      'Avec Prinvesta',
                      style: TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          );
  }
}
