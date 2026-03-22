// ============================================================
// Login Screen
// ============================================================
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:emby_theater/presentation/providers/auth_provider.dart';
import 'package:emby_theater/presentation/providers/server_provider.dart';
import 'package:emby_theater/core/constants/app_colors.dart';
import 'package:emby_theater/core/router/app_router.dart';
import 'package:emby_theater/data/datasources/remote/emby_api_service.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final server = ref.read(activeServerProvider);
    if (server == null) {
      setState(() {
        _error = '未找到服务器，请先添加服务器';
        _isLoading = false;
      });
      return;
    }

    try {
      final dio = Dio();
      final authHeader = 'MediaBrowser Client="Emby Theater", Device="Flutter", DeviceId="emby_theater_flutter_001", Version="1.0.0"';
      final response = await dio.post(
        '${server.baseUrl}/Users/AuthenticateByName',
        options: Options(headers: {
          'X-Emby-Authorization': authHeader,
          'Content-Type': 'application/json',
        }),
        data: {
          'Username': _usernameCtrl.text.trim(),
          'Pw': _passwordCtrl.text,
        },
      );

      final data = response.data as Map<String, dynamic>;
      final token = data['AccessToken'] as String;
      final userId = (data['User'] as Map<String, dynamic>)['Id'] as String;
      final username = (data['User'] as Map<String, dynamic>)['Name'] as String;

      // Update server with user info
      await ref.read(serverListProvider.notifier).updateServerCredentials(
            serverId: server.id,
            userId: userId,
            username: username,
          );

      // Save token
      await ref.read(authNotifierProvider.notifier).saveToken(server.id, token);

      if (mounted) context.go(AppRoutes.home);
    } on DioException catch (e) {
      String msg = '登录失败，请检查用户名和密码';
      if (e.response?.statusCode == 401) {
        msg = '用户名或密码错误';
      } else if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        msg = '连接超时，请检查网络';
      }
      setState(() {
        _error = msg;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = '登录失败: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final server = ref.watch(activeServerProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  const SizedBox(height: AppSpacing.xxl),
                  // Icon
                  const Icon(
                    Icons.movie_filter_rounded,
                    color: AppColors.primary,
                    size: 56,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Emby Theater',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (server != null)
                    Text(
                      server.name,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.xxl),

                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _usernameCtrl,
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: const InputDecoration(
                            hintText: '用户名',
                            prefixIcon: Icon(Icons.person_outline,
                                color: AppColors.textHint),
                          ),
                          validator: (v) =>
                              v == null || v.isEmpty ? '请输入用户名' : null,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _passwordCtrl,
                          obscureText: _obscurePassword,
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            hintText: '密码',
                            prefixIcon: const Icon(Icons.lock_outline,
                                color: AppColors.textHint),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppColors.textHint,
                              ),
                              onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                          validator: (v) =>
                              v == null || v.isEmpty ? '请输入密码' : null,
                          onFieldSubmitted: (_) => _login(),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: AppColors.error.withOpacity(0.1),
                              borderRadius: AppRadius.card,
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline,
                                    color: AppColors.error, size: 16),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: Text(
                                    _error!,
                                    style: const TextStyle(
                                        color: AppColors.error, fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xl),
                        ElevatedButton(
                          onPressed: _isLoading ? null : _login,
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('登录'),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextButton(
                          onPressed: () => context.go(AppRoutes.serverSetup),
                          child: const Text('切换服务器'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
