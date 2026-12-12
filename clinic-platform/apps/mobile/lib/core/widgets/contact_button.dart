import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../utils/contact_clinic.dart';
import '../errors/app_exception.dart';
import '../localization/app_localizations.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

class ContactButton extends StatelessWidget {
  const ContactButton({super.key, required this.phone});
  final String phone;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        icon: const Icon(PhosphorIconsBold.phone, size: 18),
        label: Text(t.contactClinic),
        onPressed: () async {
          try {
            await context.read<ContactClinic>().call(phone);
          } catch (error) {
            AppException.from(error);
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(t.contactFailed)));
            }
          }
        },
      ),
    );
  }
}
