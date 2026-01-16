import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _usersCollection = 'users';

  // Kullanıcı durumunu dinle
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Mevcut kullanıcı
  User? get currentUser => _auth.currentUser;

  // Kullanıcı adı veya email ile giriş
  Future<UserCredential> signInWithUsernameOrEmail({
    required String usernameOrEmail,
    required String password,
  }) async {
    try {
      String email = usernameOrEmail.trim();
      
      // Eğer email değilse, kullanıcı adından email'i bul
      if (!email.contains('@')) {
        final userDoc = await _firestore
            .collection(_usersCollection)
            .where('username', isEqualTo: email.toLowerCase())
            .limit(1)
            .get();
        
        if (userDoc.docs.isEmpty) {
          throw Exception('Bu kullanıcı adına kayıtlı kullanıcı bulunamadı.');
        }
        
        email = userDoc.docs.first.data()['email'] as String;
      }

      UserCredential credential;
      try {
        credential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (authError) {
        print('Firebase Auth Exception (giriş): ${authError.code} - ${authError.message}');
        throw authError; // Bu FirebaseAuthException olarak yakalanacak
      } catch (e) {
        print('signInWithEmailAndPassword genel hata: ${e.runtimeType} - $e');
        rethrow;
      }
      return credential;
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } on FirebaseException catch (e) {
      throw Exception('Firebase hatası: ${e.code} - ${e.message ?? "Bilinmeyen hata"}');
    } catch (e) {
      print('Giriş hatası: ${e.runtimeType} - $e');
      throw Exception('Giriş yapılamadı: ${e.toString()}');
    }
  }

  // Email ve şifre ile giriş (eski metod - geriye dönük uyumluluk)
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    return signInWithUsernameOrEmail(
      usernameOrEmail: email,
      password: password,
    );
  }

  // Kullanıcı adı, email ve şifre ile kayıt
  Future<UserCredential> signUpWithUsernameAndEmail({
    required String username,
    required String email,
    required String password,
  }) async {
    try {
      // Kullanıcı adının benzersiz olup olmadığını kontrol et
      final usernameCheck = await _firestore
          .collection(_usersCollection)
          .where('username', isEqualTo: username.toLowerCase())
          .limit(1)
          .get();

      if (usernameCheck.docs.isNotEmpty) {
        throw Exception('Bu kullanıcı adı zaten kullanılıyor.');
      }

      // Firebase Authentication ile kullanıcı oluştur
      UserCredential credential;
      try {
        credential = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      } on FirebaseAuthException catch (authError) {
        print('Firebase Auth Exception: ${authError.code} - ${authError.message}');
        print('Email: ${email.trim()}');
        throw authError; // Bu FirebaseAuthException olarak yakalanacak
      } catch (e) {
        print('createUserWithEmailAndPassword genel hata: ${e.runtimeType} - $e');
        rethrow;
      }

      // Firestore'da kullanıcı bilgilerini kaydet
      try {
        await _firestore.collection(_usersCollection).doc(credential.user!.uid).set({
          'username': username.toLowerCase(),
          'email': email.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      } on FirebaseException catch (firestoreError) {
        // Firestore'a yazılamazsa, oluşturulan kullanıcıyı sil
        try {
          await credential.user?.delete();
        } catch (_) {
          // Kullanıcı silme hatası görmezden gelinir
        }
        throw Exception('Firestore hatası: ${firestoreError.code} - ${firestoreError.message ?? "Bilinmeyen hata"}');
      } catch (firestoreError) {
        // Firestore'a yazılamazsa, oluşturulan kullanıcıyı sil
        try {
          await credential.user?.delete();
        } catch (_) {
          // Kullanıcı silme hatası görmezden gelinir
        }
        throw Exception('Kullanıcı bilgileri kaydedilemedi: ${firestoreError.toString()}');
      }

      return credential;
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } on FirebaseException catch (e) {
      throw Exception('Firebase hatası: ${e.code} - ${e.message ?? "Bilinmeyen hata"}');
    } on Exception catch (e) {
      // Exception mesajını direkt döndür
      rethrow;
    } catch (e) {
      // Diğer hatalar için detaylı mesaj
      print('Beklenmeyen hata tipi: ${e.runtimeType}');
      print('Hata detayı: $e');
      throw Exception('Beklenmeyen bir hata oluştu: ${e.toString()}');
    }
  }

  // Email ve şifre ile kayıt (eski metod - geriye dönük uyumluluk)
  Future<UserCredential> signUpWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    // Kullanıcı adı olmadan kayıt yapılamaz
    throw Exception('Kullanıcı adı gereklidir. signUpWithUsernameAndEmail metodunu kullanın.');
  }

  // Kullanıcı adının mevcut olup olmadığını kontrol et
  Future<bool> isUsernameAvailable(String username) async {
    final snapshot = await _firestore
        .collection(_usersCollection)
        .where('username', isEqualTo: username.toLowerCase())
        .limit(1)
        .get();
    return snapshot.docs.isEmpty;
  }

  // Kullanıcı bilgilerini getir
  Future<Map<String, dynamic>?> getUserData(String uid) async {
    final doc = await _firestore.collection(_usersCollection).doc(uid).get();
    if (doc.exists) {
      return doc.data();
    }
    return null;
  }

  // Çıkış yap
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Şifre sıfırlama
  Future<void> resetPassword(String emailOrUsername) async {
    try {
      String email = emailOrUsername.trim();
      
      // Eğer email değilse, kullanıcı adından email'i bul
      if (!email.contains('@')) {
        final userDoc = await _firestore
            .collection(_usersCollection)
            .where('username', isEqualTo: email.toLowerCase())
            .limit(1)
            .get();
        
        if (userDoc.docs.isEmpty) {
          throw Exception('Bu kullanıcı adına kayıtlı kullanıcı bulunamadı.');
        }
        
        email = userDoc.docs.first.data()['email'] as String;
      }

      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } on FirebaseException catch (e) {
      throw Exception('Firebase hatası: ${e.code} - ${e.message ?? "Bilinmeyen hata"}');
    } catch (e) {
      throw Exception('Şifre sıfırlama hatası: ${e.toString()}');
    }
  }

  // Hata mesajlarını Türkçe'ye çevir
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Bu email adresine kayıtlı kullanıcı bulunamadı.';
      case 'wrong-password':
        return 'Hatalı şifre girdiniz.';
      case 'email-already-in-use':
        return 'Bu email adresi zaten kullanılıyor.';
      case 'invalid-email':
        return 'Geçersiz email adresi.';
      case 'weak-password':
        return 'Şifre çok zayıf. En az 6 karakter olmalı.';
      case 'user-disabled':
        return 'Bu kullanıcı hesabı devre dışı bırakılmış.';
      case 'too-many-requests':
        return 'Çok fazla başarısız giriş denemesi. Lütfen daha sonra tekrar deneyin.';
      case 'operation-not-allowed':
        return 'Email/Şifre ile giriş Firebase Console\'da etkin değil. Lütfen Firebase Console > Authentication > Sign-in method > Email/Password\'ü etkinleştirin.';
      case 'invalid-api-key':
        return 'Geçersiz API anahtarı. Firebase yapılandırmasını kontrol edin.';
      case 'auth/network-request-failed':
        return 'Ağ hatası. İnternet bağlantınızı kontrol edin.';
      default:
        return 'Firebase hatası (${e.code}): ${e.message ?? "Bilinmeyen hata"}. Lütfen Firebase Console\'da Email/Password authentication provider\'ının etkin olduğundan emin olun.';
    }
  }
}
