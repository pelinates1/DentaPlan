import 'package:flutter/material.dart';
import '../core/constants/rbac_constants.dart';

class RoleBadge extends StatelessWidget {
  const RoleBadge({super.key, required this.roleCode, this.roleName});

  final String roleCode;
  final String? roleName;

  Color _color() {
    switch (roleCode) {
      case AppRoleCode.admin:
        return const Color(0xFF7C3AED);
      case AppRoleCode.secretary:
        return const Color(0xFFD97706);
      case AppRoleCode.dentist:
        return const Color(0xFF0284C7);
      case AppRoleCode.patient:
      default:
        return const Color(0xFF0F766E);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color();
    final label = roleName ?? AppRoleCode.displayName(roleCode);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
