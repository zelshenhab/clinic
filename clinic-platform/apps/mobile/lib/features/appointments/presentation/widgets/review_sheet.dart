import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/failure_message.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_components.dart';
import '../../domain/repositories/patient_tools_repository.dart';

const _star = Color(0xFFF5A524);

/// Opens the rating sheet; resolves to true when a review was saved.
Future<bool> showReviewSheet(
  BuildContext context, {
  required PatientToolsRepository tools,
  required String clinicId,
  required String appointmentId,
  required String doctorName,
  int? initialRating,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ReviewSheet(
        tools: tools,
        clinicId: clinicId,
        appointmentId: appointmentId,
        doctorName: doctorName,
        initialRating: initialRating,
      ),
    ) ??
    false;

class _ReviewSheet extends StatefulWidget {
  const _ReviewSheet({
    required this.tools,
    required this.clinicId,
    required this.appointmentId,
    required this.doctorName,
    this.initialRating,
  });
  final PatientToolsRepository tools;
  final String clinicId, appointmentId, doctorName;
  final int? initialRating;
  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  late int rating = widget.initialRating ?? 0;
  final comment = TextEditingController();
  bool busy = false;
  FailureKind? failure;

  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      await widget.tools.review(
        widget.clinicId,
        widget.appointmentId,
        rating,
        comment.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          busy = false;
          failure = AppException.from(error).kind;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              t.rateVisitTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              widget.doctorName,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.palette.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  Semantics(
                    button: true,
                    selected: i <= rating,
                    label: t.starLabel(i),
                    excludeSemantics: true,
                    child: InkResponse(
                      radius: 28,
                      onTap: busy
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              setState(() => rating = i);
                            },
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: AnimatedScale(
                          scale: i <= rating ? 1.08 : 1,
                          duration: const Duration(milliseconds: 160),
                          child: Icon(
                            i <= rating
                                ? PhosphorIconsFill.star
                                : PhosphorIconsRegular.star,
                            size: 40,
                            color: i <= rating
                                ? _star
                                : context.palette.secondary.withValues(
                                    alpha: .45,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              t.rateVisitBody,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.palette.secondary,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: comment,
              enabled: !busy,
              minLines: 2,
              maxLines: 4,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: t.reviewCommentHint),
            ),
            if (failure != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  failureMessage(t, failure),
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            const SizedBox(height: 4),
            AppButton(
              label: t.sendReview,
              busy: busy,
              onPressed: rating == 0 ? null : submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Five small stars showing a saved rating.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.rating, this.size = 16});
  final int rating;
  final double size;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= 5; i++)
        Icon(
          i <= rating ? PhosphorIconsFill.star : PhosphorIconsRegular.star,
          size: size,
          color: i <= rating
              ? _star
              : context.palette.secondary.withValues(alpha: .45),
        ),
    ],
  );
}
