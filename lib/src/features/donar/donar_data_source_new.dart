import 'package:flutter/material.dart';
import 'package:donation/src/features/donar/money_donor_link_field.dart';
import 'package:donation/utils/utils.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import 'package:intl/intl.dart';

String displayDonorRecordName(dynamic donor) {
  if (donor is! Map) return '';

  final recordName = donor['name']?.toString().trim() ?? '';
  if (recordName.isNotEmpty) return recordName;

  final moneyDonor = donor['moneyDonor'];
  if (moneyDonor is Map) {
    final donorName = moneyDonor['name']?.toString().trim() ?? '';
    if (donorName.isNotEmpty) return donorName;
  }

  return '';
}

/// Return finance records in chronological order without mutating the API
/// response. The record ID is only a tie-breaker; an edited date must determine
/// where the row appears.
List<dynamic> sortRecordsByDateAscending(Iterable<dynamic> records) {
  final sorted = List<dynamic>.from(records);
  sorted.sort((left, right) {
    final leftDate = _recordDate(left);
    final rightDate = _recordDate(right);

    if (leftDate == null && rightDate == null) {
      return _recordId(left).compareTo(_recordId(right));
    }
    if (leftDate == null) return 1;
    if (rightDate == null) return -1;

    final dateComparison = leftDate.compareTo(rightDate);
    if (dateComparison != 0) return dateComparison;
    return _recordId(left).compareTo(_recordId(right));
  });
  return sorted;
}

DateTime? _recordDate(dynamic record) {
  if (record is! Map) return null;
  final value = record['date']?.toString().trim() ?? '';
  return value.isEmpty ? null : DateTime.tryParse(value);
}

int _recordId(dynamic record) {
  if (record is! Map) return 0;
  final value = record['id'];
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

class DonarDataSource extends DataGridSource {
  /// Creates the donar data source class with required details.
  DonarDataSource({required List<dynamic> donarData}) {
    for (int i = 0; i < donarData.length; i++) {
      final donar = donarData[i];
      final date = DateTime.parse(donar['date']);

      _donarData.add(DataGridRow(cells: [
        DataGridCell<String>(
            columnName: 'စဥ်',
            value: Utils.strToMM((i + 1).toString())),
        DataGridCell<String>(
            columnName: 'ရက်စွဲ',
            value: DateFormat('dd MMM yyyy').format(date)),
        DataGridCell<String>(
            columnName: 'အမည်',
            value: displayDonorRecordName(donar)),
        DataGridCell<String>(
            columnName: 'အလှူငွေ',
            value: '${Utils.strToMM(donar['amount'].toString())} ကျပ်'),
        DataGridCell<String>(
            columnName: 'edit',
            value: ''),
        DataGridCell<String>(
            columnName: 'delete',
            value: ''),
      ]));
      _linked.add(linkedMoneyDonorId(donar) != null);
    }
  }

  final List<DataGridRow> _donarData = [];

  /// Whether each row's record belongs to a money donor, in row order.
  final List<bool> _linked = [];

  @override
  List<DataGridRow> get rows => _donarData;

  @override
  DataGridRowAdapter buildRow(DataGridRow row) {
    final index = _donarData.indexOf(row);
    final linked = index >= 0 && _linked[index];
    return DataGridRowAdapter(
        cells: row.getCells().map<Widget>((e) {
      if (e.columnName == 'အမည်') {
        // The name opens the donor's page; a record with no donor yet says so.
        return Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.all(8.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  e.value.toString(),
                  softWrap: true,
                  style: linked
                      ? const TextStyle(color: Color(0xFF1D4ED8))
                      : null,
                ),
              ),
              if (!linked) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFCD34D)),
                  ),
                  child: const Text(
                    'မချိတ်ရသေး',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF854D0E),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      }
      if (e.columnName == 'edit') {
        return Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.all(4.0),
          child: Icon(
            Icons.edit_outlined,
            size: 16,
            color: Colors.grey[500],
          ),
        );
      }
      if (e.columnName == 'delete') {
        return Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.all(4.0),
          child: Icon(
            Icons.delete_outline,
            size: 16,
            color: Colors.red[400],
          ),
        );
      }
      final bool isAmount = e.columnName == 'အလှူငွေ' || e.columnName == 'စဥ်';
      return Container(
        alignment: isAmount ? Alignment.centerRight : Alignment.centerLeft,
        padding: const EdgeInsets.all(8.0),
        child: Text(
          e.value.toString(),
          softWrap: true,
          style: TextStyle(
            color: e.columnName == 'အလှူငွေ' ? Colors.green[700] : null,
            fontWeight: e.columnName == 'အလှူငွေ' ? FontWeight.bold : null,
          ),
        ),
      );
    }).toList());
  }
}

class ExpenseDataSource extends DataGridSource {
  /// Creates the expense data source class with required details.
  ExpenseDataSource({required List<dynamic> expenseData}) {
    for (int i = 0; i < expenseData.length; i++) {
      final expense = expenseData[i];
      final date = DateTime.parse(expense['date']);

      _expenseData.add(DataGridRow(cells: [
        DataGridCell<String>(
            columnName: 'စဥ်',
            value: Utils.strToMM((i + 1).toString())),
        DataGridCell<String>(
            columnName: 'ရက်စွဲ',
            value: DateFormat('dd MMM yyyy').format(date)),
        DataGridCell<String>(
            columnName: 'အကြောင်းအရာ',
            value: expense['name'] ?? ''),
        DataGridCell<String>(
            columnName: 'အသုံးစရိတ်',
            value: '${Utils.strToMM(expense['amount'].toString())} ကျပ်'),
        DataGridCell<String>(
            columnName: 'edit',
            value: ''),
        DataGridCell<String>(
            columnName: 'delete',
            value: ''),
      ]));
    }
  }

  final List<DataGridRow> _expenseData = [];

  @override
  List<DataGridRow> get rows => _expenseData;

  @override
  DataGridRowAdapter buildRow(DataGridRow row) {
    return DataGridRowAdapter(
        cells: row.getCells().map<Widget>((e) {
      if (e.columnName == 'edit') {
        return Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.all(4.0),
          child: Icon(
            Icons.edit_outlined,
            size: 16,
            color: Colors.grey[500],
          ),
        );
      }
      if (e.columnName == 'delete') {
        return Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.all(4.0),
          child: Icon(
            Icons.delete_outline,
            size: 16,
            color: Colors.red[400],
          ),
        );
      }
      final bool isAmount = e.columnName == 'အသုံးစရိတ်' || e.columnName == 'စဥ်';
      return Container(
        alignment: isAmount ? Alignment.centerRight : Alignment.centerLeft,
        padding: const EdgeInsets.all(8.0),
        child: Text(
          e.value.toString(),
          style: TextStyle(
            color: e.columnName == 'အသုံးစရိတ်' ? Colors.red[700] : null,
            fontWeight: e.columnName == 'အသုံးစရိတ်' ? FontWeight.bold : null,
          ),
        ),
      );
    }).toList());
  }
}
