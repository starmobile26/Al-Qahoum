import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/star_mobile_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalNetworkService {
  LocalNetworkService._();
  static final LocalNetworkService instance = LocalNetworkService._();

  FirebaseFirestore? _customFirestore;
  FirebaseFirestore get _firestore =>
      _customFirestore ?? FirebaseFirestore.instance;

  static const String _cachedApprovedNetworksKey =
      'cached_approved_local_networks_v1';
  static const String _cachedApprovedNetworksTimeKey =
      'cached_approved_local_networks_time_v1';

  Stream<DocumentSnapshot<Map<String, dynamic>>?> watchMyNetwork(String uid) {
    if (uid.isEmpty) return Stream.value(null);
    try {
      return _firestore
          .collection('users')
          .doc(uid)
          .collection('local_networks')
          .doc(uid)
          .snapshots();
    } catch (_) {
      return Stream.value(null);
    }
  }

  Future<Map<String, dynamic>?> getMyNetwork(String uid) async {
    if (uid.isEmpty) return null;
    try {
      final doc = await _firestore
          .collection('users')
          .doc(uid)
          .collection('local_networks')
          .doc(uid)
          .get();
      if (doc.exists && doc.data() != null) {
        return doc.data();
      }
    } catch (e) {
      debugPrint('Error getting my network: $e');
    }
    return null;
  }

  Future<void> submitNetworkRequest({
    required String uid,
    required String networkName,
    required String city,
    String governorate = '',
    String neighborhood = '',
  }) async {
    final profile = await AuthService.instance.getCachedUserProfile();
    final ownerName = profile?['fullName'] ??
        profile?['name'] ??
        AuthService.instance.currentUser?.displayName ??
        '';
    final ownerPhone = profile?['phoneNumber'] ??
        AuthService.instance.currentUser?.phoneNumber ??
        '';

    final cleanGovernorate = governorate.trim();
    final cleanCity = city.trim();
    final cleanNeighborhood = neighborhood.trim();
    final location = [cleanGovernorate, cleanCity, cleanNeighborhood]
        .where((part) => part.isNotEmpty)
        .join(' - ');

    final data = {
      'networkId': uid,
      'ownerUid': uid,
      'ownerName': ownerName,
      'ownerPhone': ownerPhone,
      'networkName': networkName.trim(),
      'name': networkName.trim(),
      'governorate': cleanGovernorate,
      'city': cleanCity,
      'neighborhood': cleanNeighborhood,
      'location': location,
      'status': 'pending', // 'pending' | 'approved' | 'rejected'
      'categories': <Map<String, dynamic>>[],
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await _firestore
        .collection('users')
        .doc(uid)
        .collection('local_networks')
        .doc(uid)
        .set(data);

    try {
      final uri = Uri.parse('https://wefaq2.vercel.app/api/webhook');
      unawaited(http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'action': 'admin_network_alert',
              'title': 'طلب اعتماد شبكة جديدة',
              'body': 'قدم $ownerName طلباً لاعتماد وتفعيل شبكة ($networkName)',
              'networkName': networkName.trim(),
              'ownerName': ownerName.trim(),
              'userId': uid,
            }),
          )
          .timeout(const Duration(seconds: 4))
          .catchError((_) => http.Response('', 500)));
    } catch (_) {}
  }

  Future<void> addCategory(
    String uid, {
    required String name,
    required num price,
    required String validity,
    String? notes,
  }) async {
    final docRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('local_networks')
        .doc(uid);
    final snap = await docRef.get();
    if (!snap.exists) return;

    final categories = List<Map<String, dynamic>>.from(
      (snap.data()?['categories'] as List? ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map)),
    );

    final catId = 'cat_${DateTime.now().millisecondsSinceEpoch}';
    categories.add({
      'id': catId,
      'name': name.trim(),
      'price': price,
      'validity': validity.trim(),
      'notes': notes?.trim() ?? '',
      'createdAt': DateTime.now().toIso8601String(),
    });

    await docRef.update({
      'categories': categories,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateCategory(
    String uid, {
    required String categoryId,
    required String name,
    required num price,
    required String validity,
    required String notes,
  }) async {
    final docRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('local_networks')
        .doc(uid);
    final snap = await docRef.get();
    if (!snap.exists) return;

    final categories = List<Map<String, dynamic>>.from(
      (snap.data()?['categories'] as List? ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map)),
    );

    for (int i = 0; i < categories.length; i++) {
      if (categories[i]['id'] == categoryId) {
        categories[i] = {
          ...categories[i],
          'name': name.trim(),
          'price': price,
          'validity': validity.trim(),
          'notes': notes.trim(),
          'updatedAt': DateTime.now().toIso8601String(),
        };
        break;
      }
    }

    await docRef.update({
      'categories': categories,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteCategory(String uid, String categoryId) async {
    final docRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('local_networks')
        .doc(uid);
    final snap = await docRef.get();
    if (!snap.exists) return;

    final categories = List<Map<String, dynamic>>.from(
      (snap.data()?['categories'] as List? ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map)),
    );

    categories.removeWhere((item) => item['id'] == categoryId);

    await docRef.update({
      'categories': categories,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateSalesStatus(String uid, bool isPaused) async {
    final docRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('local_networks')
        .doc(uid);
    await docRef.update({
      'isSalesPaused': isPaused,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateNetworkInfo(String uid,
      {required String name, required String address}) async {
    final docRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('local_networks')
        .doc(uid);
    final cleanName = name.trim();
    final cleanAddr = address.trim();
    await docRef.set({
      'name': cleanName,
      'networkName': cleanName,
      'location': cleanAddr,
      'neighborhood': cleanAddr,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _getCardsDocRef(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('local_networks')
        .doc(uid)
        .collection('cards_data')
        .doc('cards');
  }

  Future<void> _migrateLegacyCardsIfNeeded(String uid) async {
    try {
      final newDoc = _getCardsDocRef(uid);
      final newSnap = await newDoc.get();
      if (!newSnap.exists ||
          (newSnap.data()?['cards'] as List? ?? []).isEmpty) {
        final legacyDoc = _firestore.collection('network_cards').doc(uid);
        final legacySnap = await legacyDoc.get();
        if (legacySnap.exists && legacySnap.data() != null) {
          final legacyCards = legacySnap.data()?['cards'] as List? ?? [];
          if (legacyCards.isNotEmpty) {
            final List<Map<String, dynamic>> converted = [];
            for (final item in legacyCards) {
              if (item is Map) {
                final map = Map<String, dynamic>.from(item);
                final no = (map['c'] ?? map['cardNo'])?.toString() ?? '';
                final catId =
                    (map['cat'] ?? map['categoryId'])?.toString() ?? '';
                final p = (map['p'] ?? map['price']) as num? ?? 0;
                final isUsed = map['u'] == true || map['isUsed'] == true;
                converted.add({
                  'c': no,
                  'cat': catId,
                  'p': p,
                  'u': isUsed,
                  'isUsed': isUsed,
                });
              }
            }
            await newDoc.set({
              'cards': converted,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
            try {
              await legacyDoc.delete();
            } catch (_) {}
          }
        }
      }
    } catch (e) {
      debugPrint('Cards migration check error: $e');
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>?> watchNetworkCards(
      String uid) {
    if (uid.isEmpty) return Stream.value(null);
    _migrateLegacyCardsIfNeeded(uid);
    return _getCardsDocRef(uid).snapshots();
  }

  Future<int> addCards(
    String uid, {
    required String categoryId,
    required String categoryName,
    required num price,
    required List<String> cardNumbers,
  }) async {
    await _migrateLegacyCardsIfNeeded(uid);
    final docRef = _getCardsDocRef(uid);
    final snap = await docRef.get();

    final List<Map<String, dynamic>> cards = [];
    if (snap.exists && snap.data()?['cards'] is List) {
      for (final item in snap.data()!['cards'] as List) {
        if (item is Map) {
          cards.add(Map<String, dynamic>.from(item));
        }
      }
    }

    final existingNos =
        cards.map((c) => (c['c'] ?? c['cardNo'])?.toString()).toSet();
    int addedCount = 0;

    for (final rawNo in cardNumbers) {
      final no = rawNo.trim();
      if (no.isNotEmpty && !existingNos.contains(no)) {
        cards.add({
          'c': no,
          'cat': categoryId,
          'categoryName': categoryName,
          'p': price,
          'u': false,
          'isUsed': false,
        });
        existingNos.add(no);
        addedCount++;
      }
    }

    cards.sort((a, b) {
      final aCat = (a['categoryName'] ?? a['cat'] ?? '').toString();
      final bCat = (b['categoryName'] ?? b['cat'] ?? '').toString();
      final catCmp = aCat.compareTo(bCat);
      if (catCmp != 0) return catCmp;
      final aPrice = (a['p'] ?? a['price'] ?? 0) as num;
      final bPrice = (b['p'] ?? b['price'] ?? 0) as num;
      final priceCmp = aPrice.compareTo(bPrice);
      if (priceCmp != 0) return priceCmp;
      final aNo = (a['c'] ?? a['cardNo'] ?? '').toString();
      final bNo = (b['c'] ?? b['cardNo'] ?? '').toString();
      return aNo.compareTo(bNo);
    });

    await docRef.set({
      'cards': cards,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    try {
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('local_networks')
          .doc(uid)
          .update({
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}

    return addedCount;
  }

  Future<void> deleteCard(String uid, String cardNo) async {
    final docRef = _getCardsDocRef(uid);
    final snap = await docRef.get();
    if (!snap.exists) return;

    final cards = List<Map<String, dynamic>>.from(
      (snap.data()?['cards'] as List? ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map)),
    );

    cards.removeWhere((c) => (c['c'] ?? c['cardNo'])?.toString() == cardNo);

    await docRef.set({
      'cards': cards,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<List<StarMobileNetwork>> getApprovedNetworks(
      {bool forceRefresh = false}) async {
    final prefs = await SharedPreferences.getInstance();

    if (!forceRefresh) {
      final cachedJson = prefs.getString(_cachedApprovedNetworksKey);
      final cachedTimeStr = prefs.getString(_cachedApprovedNetworksTimeKey);
      if (cachedJson != null && cachedTimeStr != null) {
        final cachedTime = DateTime.tryParse(cachedTimeStr);
        if (cachedTime != null &&
            DateTime.now().difference(cachedTime) < const Duration(hours: 6)) {
          try {
            final List decoded = jsonDecode(cachedJson);
            return decoded
                .map((item) =>
                    StarMobileNetwork.fromJson(Map<String, dynamic>.from(item)))
                .toList();
          } catch (_) {}
        }
      }
    }

    try {
      final query = await _firestore.collectionGroup('local_networks').get();

      const allowedStatuses = {'approved', 'مقبول', 'ناجحة', 'موافق', 'نشطة'};
      final List<StarMobileNetwork> networks = [];
      for (final doc in query.docs) {
        final data = doc.data();
        final status = (data['status'] ?? '').toString().toLowerCase().trim();
        if (allowedStatuses.contains(status) || status.isEmpty) {
          final rawAreas = data['coverageAreas'] ?? data['locations'] ?? [];
          final List<String> areas = rawAreas is List
              ? rawAreas.map((e) => e.toString()).toList()
              : [];
          if (data['city'] != null && data['city'].toString().isNotEmpty) {
            areas.add(data['city'].toString());
          }
          if (data['governorate'] != null &&
              data['governorate'].toString().isNotEmpty) {
            areas.add(data['governorate'].toString());
          }
          if (data['neighborhood'] != null &&
              data['neighborhood'].toString().isNotEmpty) {
            areas.add(data['neighborhood'].toString());
          }

          networks.add(StarMobileNetwork(
            id: 'local_${doc.id}',
            name: data['networkName'] ?? data['name'] ?? 'شبكة محلية',
            location: data['location'] ??
                '${data['governorate'] ?? ''} - ${data['city'] ?? ''}',
            type: 'local',
            isSalesPaused: data['isSalesPaused'] == true,
            coverageAreas: areas,
          ));
        }
      }

      await prefs.setString(
        _cachedApprovedNetworksKey,
        jsonEncode(networks.map((n) => n.toJson()).toList()),
      );
      await prefs.setString(
        _cachedApprovedNetworksTimeKey,
        DateTime.now().toIso8601String(),
      );

      return networks;
    } catch (e) {
      debugPrint('Error fetching approved networks: $e');
      return [];
    }
  }

  Stream<List<StarMobileNetwork>> watchApprovedNetworks() {
    try {
      return _firestore
          .collectionGroup('local_networks')
          .snapshots()
          .map((query) {
        const allowedStatuses = {'approved', 'مقبول', 'ناجحة', 'موافق', 'نشطة'};
        final List<StarMobileNetwork> networks = [];
        for (final doc in query.docs) {
          final data = doc.data();
          final status = (data['status'] ?? '').toString().toLowerCase().trim();
          if (allowedStatuses.contains(status) || status.isEmpty) {
            final rawAreas = data['coverageAreas'] ?? data['locations'] ?? [];
            final List<String> areas = rawAreas is List
                ? rawAreas.map((e) => e.toString()).toList()
                : [];
            if (data['city'] != null && data['city'].toString().isNotEmpty) {
              areas.add(data['city'].toString());
            }
            if (data['governorate'] != null &&
                data['governorate'].toString().isNotEmpty) {
              areas.add(data['governorate'].toString());
            }
            if (data['neighborhood'] != null &&
                data['neighborhood'].toString().isNotEmpty) {
              areas.add(data['neighborhood'].toString());
            }

            networks.add(StarMobileNetwork(
              id: 'local_${doc.id}',
              name: data['networkName'] ?? data['name'] ?? 'شبكة محلية',
              location: data['location'] ??
                  '${data['governorate'] ?? ''} - ${data['city'] ?? ''}',
              type: 'local',
              isSalesPaused: data['isSalesPaused'] == true,
              coverageAreas: areas,
            ));
          }
        }
        return networks;
      }).handleError((_) => <StarMobileNetwork>[]);
    } catch (_) {
      return const Stream.empty();
    }
  }

  Future<List<StarMobileCardClass>> getLocalNetworkCardClasses(
      String networkDocId) async {
    final cleanId = networkDocId.replaceFirst('local_', '');
    try {
      final doc = await _firestore
          .collection('users')
          .doc(cleanId)
          .collection('local_networks')
          .doc(cleanId)
          .get();
      if (!doc.exists) return [];
      if (doc.data()?['isSalesPaused'] == true) {
        throw StateError(
            'مبيعات الكروت لهذه الشبكة متوقفة حالياً من قبل إدارة الشبكة.');
      }
      final categories = doc.data()?['categories'] as List? ?? [];
      return categories.map((cat) {
        final map = Map<String, dynamic>.from(cat as Map);
        return StarMobileCardClass(
          id: map['id']?.toString() ?? '',
          name: map['name']?.toString() ?? 'فئة كرت',
          price: map['price'] as num? ?? 0,
          dataLimit: map['notes']?.toString() ?? '',
          validity: map['validity']?.toString() ?? '',
        );
      }).toList();
    } catch (e) {
      debugPrint('Error getting card classes: $e');
      return [];
    }
  }

  Future<StarMobileCardOrder> orderLocalCard({
    required String networkId,
    required String classId,
  }) async {
    final cleanId = networkId.replaceFirst('local_', '');
    final netDoc = await _firestore
        .collection('users')
        .doc(cleanId)
        .collection('local_networks')
        .doc(cleanId)
        .get();
    if (netDoc.exists && netDoc.data()?['isSalesPaused'] == true) {
      throw StateError(
          'مبيعات الكروت لهذه الشبكة متوقفة حالياً من قبل إدارة الشبكة.');
    }
    await _migrateLegacyCardsIfNeeded(cleanId);

    final docRef = _getCardsDocRef(cleanId);
    final snap = await docRef.get();
    if (!snap.exists) {
      throw StateError('لا توجد كروت متاحة حالياً لهذه الشبكة.');
    }

    final rawCards = snap.data()?['cards'] as List? ?? [];
    final List<Map<String, dynamic>> cards =
        rawCards.map((c) => Map<String, dynamic>.from(c as Map)).toList();

    final cardIndex = cards.indexWhere(
      (c) {
        final catId = (c['cat'] ?? c['categoryId'] ?? c['id'])?.toString();
        final catName = (c['categoryName'] ?? c['name'])?.toString();
        final matchesClass = (catId == classId) || (catName == classId);
        final isAvailable = (c['u'] != true) && (c['isUsed'] != true);
        return matchesClass && isAvailable;
      },
    );

    if (cardIndex == -1) {
      throw StateError('نفذت كروت هذه الفئة، يرجى المحاولة لاحقاً.');
    }

    final card = cards[cardIndex];
    card['u'] = true;
    card['isUsed'] = true;
    card['soldAt'] = DateTime.now().toIso8601String();

    await docRef.set({
      'cards': cards,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    try {
      await _firestore
          .collection('users')
          .doc(cleanId)
          .collection('local_networks')
          .doc(cleanId)
          .update({
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}

    final txId = (10000000 + Random().nextInt(90000000)).toString();
    return StarMobileCardOrder(
      transactionId: txId,
      cardNumber: (card['c'] ?? card['cardNo'])?.toString() ?? '',
      cardPassword: '',
      price: (card['p'] ?? card['price']) as num? ?? 0,
    );
  }

  Future<void> creditNetworkOwnerSalesShare({
    required String ownerUid,
    required double cardPrice,
    required String networkName,
    required String className,
    required String cardNumber,
    required String operationId,
    String buyerName = '',
    String buyerAccount = '',
  }) async {
    if (ownerUid.isEmpty || cardPrice <= 0) return;

    final double netOwnerAmount = (cardPrice * 0.90);

    try {
      final ownerRef = _firestore.collection('users').doc(ownerUid);
      final historyRef = ownerRef.collection('transactions').doc('history');

      final historyEntry = <String, dynamic>{
        'id': operationId,
        't': 'إيداع رصيد الشبكة',
        'transactionType': 'إيداع رصيد الشبكة',
        'type': 'network_deposit',
        'cat': className,
        'categoryName': className,
        'className': className,
        'd': DateTime.now().toIso8601String(),
        'date': DateTime.now().toIso8601String(),
        'a': netOwnerAmount,
        'amount': netOwnerAmount,
        'r': 'جاهز',
        'readiness': 'جاهز',
        's': 'completed',
        'direction': 'credit',
        'net': networkName,
      };

      final batch = _firestore.batch();

      batch.update(ownerRef, {
        'balance': FieldValue.increment(netOwnerAmount),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      batch.set(
        historyRef,
        {
          'lastUpdated': FieldValue.serverTimestamp(),
          'schema': 'compact_v1',
          'list': FieldValue.arrayUnion([historyEntry]),
        },
        SetOptions(merge: true),
      );

      await batch.commit();
    } catch (e) {
      debugPrint('Error crediting network owner: $e');
    }
  }

  Future<void> reconcileOwnerUncreditedSales(String ownerUid) async {
    if (ownerUid.isEmpty) return;
    try {
      final cardsDoc = await _getCardsDocRef(ownerUid).get();
      if (!cardsDoc.exists || cardsDoc.data() == null) return;

      final rawCards = cardsDoc.data()?['cards'] as List? ?? [];
      final soldCards = <Map<String, dynamic>>[];
      for (final c in rawCards) {
        if (c is Map && (c['u'] == true || c['isUsed'] == true)) {
          soldCards.add(Map<String, dynamic>.from(c));
        }
      }

      if (soldCards.isEmpty) return;

      final ownerRef = _firestore.collection('users').doc(ownerUid);
      final historyRef = ownerRef.collection('transactions').doc('history');
      final historyDoc = await historyRef.get();
      final historyList = (historyDoc.data()?['list'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      final creditedCardNos = <String>{};
      for (final h in historyList) {
        if (h['type'] == 'network_deposit' ||
            '${h['t'] ?? h['transactionType'] ?? ''}'
                .contains('إيداع رصيد الشبكة')) {
          final cardNo = (h['card'] ?? h['cardNumber'] ?? h['id'])?.toString();
          if (cardNo != null && cardNo.isNotEmpty) {
            creditedCardNos.add(cardNo);
          }
        }
      }

      final uncreditedCards = soldCards.where((c) {
        final cardNo = (c['c'] ?? c['cardNo'] ?? '').toString();
        final opId = (c['soldAt'] ?? '').toString();
        return !creditedCardNos.contains(cardNo) &&
            !creditedCardNos.contains(opId);
      }).toList();

      if (uncreditedCards.isEmpty) return;

      double totalNetToAdd = 0.0;
      final newEntries = <Map<String, dynamic>>[];

      for (final card in uncreditedCards) {
        final price = (card['p'] ?? card['price']) as num? ?? 0;
        final double net = price.toDouble() * 0.90;
        final className =
            (card['categoryName'] ?? card['cat'] ?? 'كرت شبكة').toString();
        final cardNo = (card['c'] ?? card['cardNo'] ?? '').toString();
        final soldDate =
            (card['soldAt'] ?? DateTime.now().toIso8601String()).toString();
        final opId = (10000000 + Random().nextInt(90000000)).toString();

        totalNetToAdd += net;
        newEntries.add({
          'id': opId,
          't': 'إيداع رصيد الشبكة',
          'transactionType': 'إيداع رصيد الشبكة',
          'type': 'network_deposit',
          'cat': className,
          'categoryName': className,
          'className': className,
          'card': cardNo,
          'd': soldDate,
          'date': soldDate,
          'a': net,
          'amount': net,
          'r': 'جاهز',
          'readiness': 'جاهز',
          's': 'completed',
          'direction': 'credit',
        });
      }

      if (totalNetToAdd > 0) {
        await _firestore.runTransaction((tx) async {
          final ownerSnap = await tx.get(ownerRef);
          if (!ownerSnap.exists) return;
          final double curBal =
              (ownerSnap.data()?['balance'] as num?)?.toDouble() ?? 0.0;
          final double newBal = curBal + totalNetToAdd;

          tx.update(ownerRef, {
            'balance': newBal,
            'updatedAt': FieldValue.serverTimestamp(),
          });

          tx.set(
            historyRef,
            {
              'lastUpdated': FieldValue.serverTimestamp(),
              'schema': 'compact_v1',
              'list': FieldValue.arrayUnion(newEntries),
            },
            SetOptions(merge: true),
          );
        });
      }
    } catch (e) {
      debugPrint('Error reconciling owner sales: $e');
    }
  }
}
