import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../orders/domain/entities/order.dart';
import '../bloc/create_dispute_cubit.dart';

class CreateDisputePage extends StatelessWidget {
  const CreateDisputePage({super.key, this.orderId});

  /// Optional: when launched from an order screen, preselects that order.
  final String? orderId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CreateDisputeCubit>(
      create: (_) => sl<CreateDisputeCubit>()..loadEligibleOrders(),
      child: _CreateDisputeView(preselectOrderId: orderId),
    );
  }
}

const _presetReasons = [
  'Driver did not arrive',
  'Driver was rude',
  'Wrong price charged',
  'Unsafe driving',
  'Other',
];

class _CreateDisputeView extends StatefulWidget {
  const _CreateDisputeView({this.preselectOrderId});
  final String? preselectOrderId;

  @override
  State<_CreateDisputeView> createState() => _CreateDisputeViewState();
}

class _CreateDisputeViewState extends State<_CreateDisputeView> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _selectedOrderId;

  @override
  void initState() {
    super.initState();
    _selectedOrderId = widget.preselectOrderId;
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    if (_selectedOrderId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a trip')),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    context.read<CreateDisputeCubit>().submit(
          orderId: _selectedOrderId!,
          reason: _reasonController.text.trim(),
          description: _descriptionController.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Report a problem'),
        centerTitle: true,
        titleTextStyle: const TextStyle(
          color: AppColors.black,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      body: BlocConsumer<CreateDisputeCubit, CreateDisputeState>(
        listener: (context, state) {
          if (state.status == CreateDisputeStatus.success) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Complaint submitted')),
            );
            context.pop(true);
          } else if (state.status == CreateDisputeStatus.failure &&
              state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.errorMessage!)),
            );
          }
        },
        builder: (context, state) {
          if (state.status == CreateDisputeStatus.loadingOrders ||
              state.status == CreateDisputeStatus.initial) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          if (state.orders.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No eligible trips to report.\nYou can report a problem on accepted, completed or cancelled trips.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.grey, fontSize: 14),
                ),
              ),
            );
          }
          final submitting = state.status == CreateDisputeStatus.submitting;
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
              children: [
                const _Label('Trip'),
                const SizedBox(height: 8),
                _OrderSelector(
                  orders: state.orders,
                  selectedId: _selectedOrderId,
                  onSelected: (id) => setState(() => _selectedOrderId = id),
                ),
                const SizedBox(height: 20),
                const _Label('Reason'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final r in _presetReasons)
                      _ReasonChip(
                        label: r,
                        selected: _reasonController.text == r,
                        onTap: () => setState(() => _reasonController.text = r),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _reasonController,
                  maxLength: 100,
                  decoration: _inputDecoration('Short reason (min 3 chars)'),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.length < 3) return 'Please enter at least 3 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                const _Label('Description'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 5,
                  maxLength: 2000,
                  decoration: _inputDecoration(
                    'Describe what happened (min 10 chars)',
                  ),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.length < 10) {
                      return 'Please describe with at least 10 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: submitting ? null : () => _submit(context),
                    child: submitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onPrimary,
                            ),
                          )
                        : const Text(
                            'Submit complaint',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.lightGrey),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.lightGrey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.grey,
        ),
      );
}

class _ReasonChip extends StatelessWidget {
  const _ReasonChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.lightGrey,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.onPrimary : AppColors.charcoal,
          ),
        ),
      ),
    );
  }
}

class _OrderSelector extends StatelessWidget {
  const _OrderSelector({
    required this.orders,
    required this.selectedId,
    required this.onSelected,
  });

  final List<TripOrder> orders;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final o in orders)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: () => onSelected(o.id),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selectedId == o.id
                        ? AppColors.primary
                        : AppColors.lightGrey,
                    width: selectedId == o.id ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      selectedId == o.id
                          ? PhosphorIconsFill.checkCircle
                          : PhosphorIconsRegular.circle,
                      size: 20,
                      color: selectedId == o.id
                          ? AppColors.primary
                          : AppColors.lightGrey,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _routeLabel(o),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.black,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${o.status.wire}${o.createdAt != null ? ' · ${_date(o.createdAt!)}' : ''}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.grey,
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
      ],
    );
  }

  String _routeLabel(TripOrder o) {
    final from = o.fromRegionName ?? o.pickupAddress ?? 'Trip';
    final to = o.toRegionName ?? o.dropoffAddress ?? '';
    return to.isEmpty ? from : '$from → $to';
  }

  String _date(DateTime d) {
    final l = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(l.day)}.${two(l.month)}.${l.year}';
  }
}
