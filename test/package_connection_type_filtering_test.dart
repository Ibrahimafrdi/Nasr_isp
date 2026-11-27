import 'package:flutter_test/flutter_test.dart';
import 'package:nasr_isp/core/constants/app_constants.dart';
import 'package:nasr_isp/features/packages/data/models/package_model.dart';
import 'package:nasr_isp/features/packages/domain/entities/package_entity.dart';

void main() {
  group('PackageEntity connection type filtering tests', () {
    final now = DateTime.now();

    final wirelessPkg = PackageEntity(
      id: 'pkg_w1',
      name: '10 Mbps Wireless',
      speedMbps: 10,
      price: 3000,
      costPrice: 1239,
      connectionType: ConnectionType.wireless,
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );

    final fibrePkg = PackageEntity(
      id: 'pkg_f1',
      name: '10 Mbps Fibre',
      speedMbps: 10,
      price: 2000,
      costPrice: 1239,
      connectionType: ConnectionType.opticalFibre,
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );

    final legacyFiberPkg = PackageEntity(
      id: 'pkg_f2',
      name: 'Fiber 5MB',
      speedMbps: 5,
      price: 1500,
      costPrice: 1000,
      connectionType: ConnectionType.opticalFibre,
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );

    test('Wireless selection only matches wireless packages', () {
      expect(wirelessPkg.matchesConnectionType(ConnectionType.wireless), isTrue);
      expect(fibrePkg.matchesConnectionType(ConnectionType.wireless), isFalse);
      expect(legacyFiberPkg.matchesConnectionType(ConnectionType.wireless), isFalse);
    });

    test('Optical Fibre selection only matches optical fibre packages', () {
      expect(fibrePkg.matchesConnectionType(ConnectionType.opticalFibre), isTrue);
      expect(legacyFiberPkg.matchesConnectionType(ConnectionType.opticalFibre), isTrue);
      expect(wirelessPkg.matchesConnectionType(ConnectionType.opticalFibre), isFalse);
    });
  });

  group('PackageModel deserialization tests', () {
    test('parses fiber/fibre aliases correctly', () {
      final modelFiber = PackageModel.fromMap({
        'id': '1',
        'name': 'Fiber 5MB',
        'speedMbps': 5,
        'price': 1500,
        'costPrice': 1000,
        'connectionType': 'fiber',
      });
      expect(modelFiber.connectionType, ConnectionType.opticalFibre);

      final modelOpticalFibre = PackageModel.fromMap({
        'id': '2',
        'name': '10 Mbps Fibre',
        'speedMbps': 10,
        'price': 2000,
        'costPrice': 1239,
        'connectionType': 'opticalFibre',
      });
      expect(modelOpticalFibre.connectionType, ConnectionType.opticalFibre);

      final modelFibre = PackageModel.fromMap({
        'id': '3',
        'name': '15 Mbps Fibre',
        'speedMbps': 15,
        'price': 2500,
        'costPrice': 1398,
        'connectionType': 'fibre',
      });
      expect(modelFibre.connectionType, ConnectionType.opticalFibre);

      final modelWireless = PackageModel.fromMap({
        'id': '4',
        'name': '10 Mbps Wireless',
        'speedMbps': 10,
        'price': 3000,
        'costPrice': 1239,
        'connectionType': 'wireless',
      });
      expect(modelWireless.connectionType, ConnectionType.wireless);
    });

    test('infers connectionType from name if missing in map', () {
      final modelNullType = PackageModel.fromMap({
        'id': '5',
        'name': 'Fiber 5MB',
        'speedMbps': 5,
        'price': 1500,
        'costPrice': 1000,
      });
      expect(modelNullType.connectionType, ConnectionType.opticalFibre);

      final modelWirelessName = PackageModel.fromMap({
        'id': '6',
        'name': '8 Mbps Wireless',
        'speedMbps': 8,
        'price': 2500,
        'costPrice': 1115,
      });
      expect(modelWirelessName.connectionType, ConnectionType.wireless);
    });
  });
}
