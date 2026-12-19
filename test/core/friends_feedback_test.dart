import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/data/models/app_config_mapper.dart';
import 'package:nabdh_alyaman/data/models/donor_search_result.dart';
import 'package:nabdh_alyaman/domain/entities/app_notification.dart';
import 'package:nabdh_alyaman/domain/entities/global_app_data.dart';

void main() {
  test('drawer credit: default, edited, hidden with a space', () {
    final mapper = AppConfigMapper();
    final none = mapper.toGlobalAppData({});
    expect(none.creditText, GlobalAppData.defaultCreditText);
    expect(none.creditUrl, GlobalAppData.defaultCreditUrl);
    final set = mapper.toGlobalAppData({
      'credit_text': 'بواسطة telqaia.com',
      'credit_url': 'https://telqaia.com',
    });
    expect(set.creditText, 'بواسطة telqaia.com');
    expect(set.creditUrl, 'https://telqaia.com');
    expect(mapper.toGlobalAppData({'credit_text': ' '}).creditText, '');
  });

  test('a notification says its request was closed', () {
    const open = AppNotification(
      id: 1,
      title: 't',
      body: 'b',
      createdAt: '',
      isRead: false,
      requestStatus: 'OPEN',
    );
    const cancelled = AppNotification(
      id: 2,
      title: 't',
      body: 'b',
      createdAt: '',
      isRead: false,
      requestStatus: 'CANCELLED',
    );
    expect(open.closedLabel, isNull);
    expect(cancelled.closedLabel, 'أُلغي هذا الطلب');
  });

  test('the first search page carries the area totals per type', () {
    final page = DonorSearchPageResult.fromJson({
      'items': [],
      'byBloodType': {'O+': 22},
    });
    expect(page.typeTotals, {'O+': 22});
  });
}
