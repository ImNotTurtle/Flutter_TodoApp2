import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DateTimeSelector extends StatelessWidget {
  const DateTimeSelector({
    super.key,
    required this.initialTime,
    required this.initialDate,
    required this.onTimeSelect,
    required this.onDateSelect,
  });

  final TimeOfDay initialTime;
  final DateTime initialDate;
  final void Function(TimeOfDay) onTimeSelect;
  final void Function(DateTime) onDateSelect;

  @override
  Widget build(BuildContext context) {
    // Sử dụng Row cho hiệu suất tốt hơn Wrap trong trường hợp đơn giản này
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(Icons.timer_outlined),
          onPressed: () async {
            final newTime = await showTimePicker(
              context: context,
              initialTime: initialTime,
            );
            if (newTime != null) {
              onTimeSelect(newTime);
            }
          },
        ),
        Text(
          initialTime.format(context),
        ),
        const SizedBox(width: 8.0),
        IconButton(
          icon: const Icon(Icons.calendar_month),
          onPressed: () async {
            final newDate = await showDatePicker(
              context: context,
              firstDate: DateTime(1900),
              lastDate: DateTime(2100),
              initialDate: initialDate,
            );
            if (newDate != null) {
              onDateSelect(newDate);
            }
          },
        ),
        Text(DateFormat('dd/MM/yy').format(initialDate)),
      ],
    );
  }
}
