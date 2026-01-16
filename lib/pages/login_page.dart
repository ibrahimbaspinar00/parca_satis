import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameOrEmailController = TextEditingController(); // Giriş için tek alan
  final _usernameController = TextEditingController(); // Kayıt için kullanıcı adı
  final _emailController = TextEditingController(); // Kayıt için email
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSignUp = false;
  bool _isCheckingUsername = false;

  @override
  void dispose() {
    _usernameOrEmailController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        if (_isSignUp) {
          // Kayıt ol
          await _authService.signUpWithUsernameAndEmail(
            username: _usernameController.text,
            email: _emailController.text,
            password: _passwordController.text,
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Kayıt başarılı! Giriş yapabilirsiniz.'),
                backgroundColor: Colors.green,
              ),
            );
            setState(() {
              _isSignUp = false;
              _formKey.currentState?.reset();
            });
          }
        } else {
          // Giriş yap - kullanıcı adı veya email ile (tek alan)
          await _authService.signInWithUsernameOrEmail(
            usernameOrEmail: _usernameOrEmailController.text,
            password: _passwordController.text,
          );
          // Başarılı giriş - authStateChanges stream'i otomatik yönlendirecek
        }
      } catch (e) {
        if (mounted) {
          String errorMessage = 'Bir hata oluştu';
          
          // Hata mesajını detaylı şekilde al
          if (e is Exception) {
            final errorStr = e.toString();
            // "Exception: " kısmını kaldır
            if (errorStr.startsWith('Exception: ')) {
              errorMessage = errorStr.substring(11);
            } else {
              errorMessage = errorStr;
            }
          } else {
            errorMessage = e.toString();
          }
          
          // Eğer hala "Error" gibi genel bir mesaj varsa, daha fazla detay ekle
          if (errorMessage == 'Error' || errorMessage.isEmpty || errorMessage == 'Bir hata oluştu') {
            errorMessage = 'Bir hata oluştu. Lütfen konsolu kontrol edin.';
          }
          
          // Konsola da yazdır (debug için)
          print('=== HATA DETAYI ===');
          print('Hata tipi: ${e.runtimeType}');
          print('Hata mesajı: $e');
          print('Hata string: ${e.toString()}');
          if (e is Exception) {
            print('Exception toString: ${e.toString()}');
          }
          print('==================');
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 6),
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  Future<void> _checkUsernameAvailability() async {
    if (_usernameController.text.trim().isEmpty) return;

    setState(() {
      _isCheckingUsername = true;
    });

    try {
      final isAvailable = await _authService.isUsernameAvailable(
        _usernameController.text.trim(),
      );
      if (mounted) {
        if (!isAvailable) {
          _formKey.currentState?.validate();
        }
      }
    } catch (e) {
      // Hata durumunda sessizce devam et
    } finally {
      if (mounted) {
        setState(() {
          _isCheckingUsername = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.blue.shade50,
              Colors.blue.shade100,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 400),
                  padding: const EdgeInsets.all(32.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.admin_panel_settings,
                          size: 48,
                          color: Colors.blue.shade600,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _isSignUp ? 'Kayıt Ol' : 'Giriş Yap',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade700,
                              ),
                        ),
                        const SizedBox(height: 24),
                        // GİRİŞ MODU: Tek alan (kullanıcı adı veya email)
                        // KAYIT MODU: Kullanıcı adı ve email ayrı ayrı
                        if (!_isSignUp) ...[
                          // Giriş modu - tek alan
                          TextFormField(
                            controller: _usernameOrEmailController,
                            decoration: InputDecoration(
                              labelText: 'Kullanıcı Adı veya Email',
                              hintText: 'Kullanıcı adınızı veya email adresinizi giriniz',
                              prefixIcon: const Icon(Icons.person, size: 20),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            textInputAction: TextInputAction.next,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Kullanıcı adı veya email gereklidir';
                              }
                              return null;
                            },
                          ),
                        ] else ...[
                          // Kayıt modu - kullanıcı adı
                          TextFormField(
                            controller: _usernameController,
                            decoration: InputDecoration(
                              labelText: 'Kullanıcı Adı *',
                              hintText: 'Kullanıcı adınızı giriniz',
                              prefixIcon: const Icon(Icons.person, size: 20),
                              suffixIcon: _isCheckingUsername
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: Padding(
                                        padding: EdgeInsets.all(12.0),
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      ),
                                    )
                                  : null,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => _checkUsernameAvailability(),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Kullanıcı adı gereklidir';
                              }
                              if (value.length < 3) {
                                return 'Kullanıcı adı en az 3 karakter olmalıdır';
                              }
                              if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value)) {
                                return 'Kullanıcı adı sadece harf, rakam ve _ içerebilir';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          // Kayıt modu - email
                          TextFormField(
                            controller: _emailController,
                            decoration: InputDecoration(
                              labelText: 'Email *',
                              hintText: 'Email adresinizi giriniz',
                              prefixIcon: const Icon(Icons.email, size: 20),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Email adresi gereklidir';
                              }
                              if (!value.contains('@')) {
                                return 'Geçerli bir email adresi giriniz';
                              }
                              return null;
                            },
                          ),
                        ],
                        const SizedBox(height: 16),
                        // Şifre alanı
                        TextFormField(
                          controller: _passwordController,
                          decoration: InputDecoration(
                            labelText: 'Şifre',
                            prefixIcon: const Icon(Icons.lock, size: 20),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                size: 20,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          obscureText: _obscurePassword,
                          textInputAction: _isSignUp ? TextInputAction.next : TextInputAction.done,
                          onFieldSubmitted: _isSignUp ? null : (_) => _handleSubmit(),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Şifre gereklidir';
                            }
                            if (value.length < 6) {
                              return 'Şifre en az 6 karakter olmalıdır';
                            }
                            return null;
                          },
                        ),
                        // Şifre doğrulama alanı (sadece kayıt modunda)
                        if (_isSignUp) ...[
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _confirmPasswordController,
                            decoration: InputDecoration(
                              labelText: 'Şifre Tekrar *',
                              prefixIcon: const Icon(Icons.lock_outline, size: 20),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirmPassword
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscureConfirmPassword = !_obscureConfirmPassword;
                                  });
                                },
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            obscureText: _obscureConfirmPassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _handleSubmit(),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Şifre tekrar gereklidir';
                              }
                              if (value != _passwordController.text) {
                                return 'Şifreler eşleşmiyor';
                              }
                              return null;
                            },
                          ),
                        ],
                        if (!_isSignUp) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => _showPasswordResetDialog(),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Şifremi Unuttum',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: _isLoading ? null : _handleSubmit,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            backgroundColor: Colors.blue.shade600,
                            foregroundColor: Colors.white,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor:
                                        AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : Text(
                                  _isSignUp ? 'Kayıt Ol' : 'Giriş Yap',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _isSignUp
                                  ? 'Zaten hesabınız var mı?'
                                  : 'Hesabınız yok mu?',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 13,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _isSignUp = !_isSignUp;
                                  _formKey.currentState?.reset();
                                  _usernameOrEmailController.clear();
                                  _usernameController.clear();
                                  _emailController.clear();
                                  _passwordController.clear();
                                  _confirmPasswordController.clear();
                                });
                              },
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                _isSignUp ? 'Giriş Yap' : 'Kayıt Ol',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showPasswordResetDialog() {
    final emailOrUsernameController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Şifre Sıfırlama', style: TextStyle(fontSize: 18)),
        content: TextField(
          controller: emailOrUsernameController,
          decoration: const InputDecoration(
            labelText: 'Email veya Kullanıcı Adı',
            hintText: 'Email veya kullanıcı adınızı giriniz',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (emailOrUsernameController.text.isNotEmpty) {
                try {
                  await _authService.resetPassword(emailOrUsernameController.text);
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Şifre sıfırlama linki email adresinize gönderildi.',
                        ),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(e.toString()),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              }
            },
            child: const Text('Gönder'),
          ),
        ],
      ),
    );
  }
}
