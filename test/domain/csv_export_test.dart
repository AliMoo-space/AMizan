import 'package:flutter_test/flutter_test.dart';
import 'package:amizan/domain/services/csv_export.dart';

void main() {
  test('headers and plain rows are written as-is', () {
    final csv = CsvExport.build(
      <String>['id', 'title', 'amount_minor'],
      <List<String>>[
        <String>['1', 'Salary', '1000000'],
        <String>['2', 'Lunch', '25000'],
      ],
    );
    expect(
      csv,
      'id,title,amount_minor\n1,Salary,1000000\n2,Lunch,25000\n',
    );
  });

  test('commas, quotes and line breaks are escaped', () {
    final csv = CsvExport.build(
      <String>['title', 'notes'],
      <List<String>>[
        <String>['Shop, downtown', 'said "hello"\nagain'],
      ],
    );
    expect(
      csv,
      'title,notes\n"Shop, downtown","said ""hello""\nagain"\n',
    );
  });

  test('empty rows produce only the header', () {
    expect(CsvExport.build(<String>['id', 'name'], <List<String>>[]),
        'id,name\n');
  });
}
