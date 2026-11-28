import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  // ── Base URLs ────────────────────────────────────
  static const String _baseUrl = 'http://127.0.0.1:8000/api';
  // ignore: unused_field  – reserved for main-admin/* API calls
  static const String _adminUrl = 'http://127.0.0.1:8000/api/main-admin';
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'auth_user';

  static Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'X-Requested-With': 'XMLHttpRequest',
      };

  // ── Role Constants ───────────────────────────────
  static const String roleMainAdmin = 'main_admin';
  static const String roleFarmAdmin = 'farm_admin';
  static const String roleFarmUser  = 'farm_user';

  // ── Role Helpers ─────────────────────────────────
  static Future<String?> getUserRole() async {
    final user = await getUser();
    return user?['role']?.toString();
  }

  static Future<bool> isMainAdmin() async =>
      (await getUserRole()) == roleMainAdmin;

  static Future<bool> isFarmAdmin() async {
    final r = await getUserRole();
    return r == roleFarmAdmin || r == roleMainAdmin;
  }

  static Future<bool> isFarmUser() async =>
      (await getUserRole()) == roleFarmUser;

  /// Returns true when user can write (create/update/delete) on a module.
  /// Both main_admin and farm_user have full data CRUD access.
  static Future<bool> canWrite(String module) async {
    final user = await getUser();
    final role = user?['role']?.toString() ?? '';
    if (role == roleMainAdmin || role == roleFarmUser || role == roleFarmAdmin) {
      return true;
    }
    final perms = user?['permissions'];
    if (perms is Map) return perms[module] == true;
    return false;
  }

  // ──────────────────────────────────────────────
  // Register (creates farm_user)
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String role = roleFarmUser,
  }) async {
    try {
      developer.log('Registering: $email ($role)', name: 'AuthService');

      final body = <String, dynamic>{
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password, // Laravel requires this field
        'role': role,
      };

      final response = await http.post(
        Uri.parse('$_baseUrl/register'),
        headers: _headers,
        body: jsonEncode(body),
      );

      developer.log('Register status: ${response.statusCode}', name: 'AuthService');
      developer.log('Register body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (data['success'] == true) {
          final token = data['data']['token'] as String;
          final user = data['data']['user'] as Map<String, dynamic>;
          await _saveSession(token, user);
          return {
            'success': true,
            'message': data['message'],
            'data': data['data'],
          };
        }
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Registration failed. Please try again.',
      };
    } catch (e, stack) {
      developer.log('Register error: $e\n$stack', name: 'AuthService');
      return {
        'success': false,
        'message': 'Connection error: ${e.toString()}',
      };
    }
  }

  // ──────────────────────────────────────────────
  // Login
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      developer.log('Logging in: $email', name: 'AuthService');

      final response = await http.post(
        Uri.parse('$_baseUrl/login'),
        headers: _headers,
        body: jsonEncode({'email': email, 'password': password}),
      );

      developer.log('Login status: ${response.statusCode}', name: 'AuthService');
      developer.log('Login body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (data['success'] == true) {
          final token = data['data']['token'] as String;
          final user = data['data']['user'] as Map<String, dynamic>;
          await _saveSession(token, user);
          return {
            'success': true,
            'message': data['message'],
            'data': data['data'],
          };
        }
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Login failed. Please check your credentials.',
      };
    } catch (e, stack) {
      developer.log('Login error: $e\n$stack', name: 'AuthService');
      return {
        'success': false,
        'message': 'Connection error: ${e.toString()}',
      };
    }
  }

  // ──────────────────────────────────────────────
  // Get Profile
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getProfile() async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      developer.log('Fetching profile...', name: 'AuthService');

      final response = await http.get(
        Uri.parse('$_baseUrl/profile'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
      );

      developer.log('Profile status: ${response.statusCode}', name: 'AuthService');
      developer.log('Profile body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final userData = data['data']?['user'];
        if (userData is Map<String, dynamic>) {
          await saveUserLocally(userData);
        }
        return {
          'success': true,
          'message': data['message'],
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load profile.',
      };
    } catch (e, stack) {
      developer.log('Profile error: $e\n$stack', name: 'AuthService');
      return {'success': false, 'message': 'Connection error: ${e.toString()}'};
    }
  }

  // ──────────────────────────────────────────────
  // Update Profile
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> updateProfile({
    required String name,
    required String email,
    String? role,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final Map<String, dynamic> body = {
        'name': name,
        'email': email,
      };
      if (role != null && role.isNotEmpty) {
        body['role'] = role;
      }

      developer.log('Updating profile: $body', name: 'AuthService');

      final response = await http.put(
        Uri.parse('$_baseUrl/profile'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      developer.log('Update profile status: ${response.statusCode}', name: 'AuthService');
      developer.log('Update profile body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final updatedUser = data['data']?['user'] as Map<String, dynamic>?;
        if (updatedUser != null) {
          await saveUserLocally(updatedUser);
        }
        return {
          'success': true,
          'message': data['message'] ?? 'Profile updated successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update profile.',
      };
    } catch (e, stack) {
      developer.log('Update profile error: $e\n$stack', name: 'AuthService');
      return {'success': false, 'message': 'Connection error: ${e.toString()}'};
    }
  }

  // ──────────────────────────────────────────────
  // Create Farm
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> createFarm({
    required String name,
    required String ownerName,
    required String phone,
    required String email,
    required String address,
    required String city,
    required String state,
    required String pincode,
    String description = '',
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      developer.log('Creating farm: $name', name: 'AuthService');

      final response = await http.post(
        Uri.parse('$_baseUrl/farms'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'name': name,
          'owner_name': ownerName,
          'phone': phone,
          'email': email,
          'address': address,
          'city': city,
          'state': state,
          'pincode': pincode,
          'description': description,
        }),
      );

      developer.log('Farm status: ${response.statusCode}', name: 'AuthService');
      developer.log('Farm body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data['success'] == true) {
        return {
          'success': true,
          'message': data['message'],
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create farm.',
      };
    } catch (e, stack) {
      developer.log('Farm error: $e\n$stack', name: 'AuthService');
      return {'success': false, 'message': 'Connection error: ${e.toString()}'};
    }
  }

  // ──────────────────────────────────────────────
  // Get All Farms
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getFarms() async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      developer.log('Fetching farms...', name: 'AuthService');

      final response = await http.get(
        Uri.parse('$_baseUrl/farms'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
      );

      developer.log('Farms status: ${response.statusCode}', name: 'AuthService');
      developer.log('Farms body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'],
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load farms.',
      };
    } catch (e, stack) {
      developer.log('getFarms error: $e\n$stack', name: 'AuthService');
      return {'success': false, 'message': 'Connection error: ${e.toString()}'};
    }
  }

  // ──────────────────────────────────────────────
  // Update Farm
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> updateFarm({
    required int farmId,
    required String name,
    required String ownerName,
    required String phone,
    required String email,
    required String address,
    required String city,
    required String state,
    required String pincode,
    String description = '',
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      developer.log('Updating farm #$farmId', name: 'AuthService');

      final response = await http.put(
        Uri.parse('$_baseUrl/farms/$farmId'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'name': name,
          'owner_name': ownerName,
          'phone': phone,
          'email': email,
          'address': address,
          'city': city,
          'state': state,
          'pincode': pincode,
          'description': description,
        }),
      );

      developer.log('Update farm status: ${response.statusCode}', name: 'AuthService');
      developer.log('Update farm body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'],
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update farm.',
      };
    } catch (e, stack) {
      developer.log('updateFarm error: $e\n$stack', name: 'AuthService');
      return {'success': false, 'message': 'Connection error: ${e.toString()}'};
    }
  }

  // ──────────────────────────────────────────────
  // Animals API
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> createAnimal({
    required int farmId,
    required int animalTypeId,
    int? breedId,
    int? parentId,
    required String tagNumber,
    String? name,
    required String gender,
    String? dateOfBirth,
    String? purchaseDate,
    String? purchasePrice,
    String? color,
    String? weight,
    String status = 'active',
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      developer.log('Creating animal: $tagNumber for farm $farmId',
          name: 'AuthService');

      final body = <String, dynamic>{
        'farm_id': farmId,
        'animal_type_id': animalTypeId,
        'tag_number': tagNumber,
        'gender': gender,
        'status': status,
      };

      if (breedId != null) body['breed_id'] = breedId;
      if (parentId != null) body['parent_id'] = parentId;
      if (name != null && name.trim().isNotEmpty) body['name'] = name.trim();
      if (dateOfBirth != null && dateOfBirth.isNotEmpty) {
        body['date_of_birth'] = dateOfBirth;
      }
      if (purchaseDate != null && purchaseDate.isNotEmpty) {
        body['purchase_date'] = purchaseDate;
      }
      if (purchasePrice != null && purchasePrice.isNotEmpty) {
        body['purchase_price'] = purchasePrice;
      }
      if (color != null && color.trim().isNotEmpty) {
        body['color'] = color.trim();
      }
      if (weight != null && weight.isNotEmpty) {
        body['weight'] = weight;
      }
      if (notes != null && notes.trim().isNotEmpty) {
        body['notes'] = notes.trim();
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/animals'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      developer.log('Create animal status: ${response.statusCode}',
          name: 'AuthService');
      developer.log('Create animal body: ${response.body}',
          name: 'AuthService');

      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Animal created successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create animal.',
        'errors': data['errors'],
      };
    } catch (e, stack) {
      developer.log('createAnimal error: $e\n$stack', name: 'AuthService');
      return {'success': false, 'message': 'Connection error: ${e.toString()}'};
    }
  }

  static Future<Map<String, dynamic>> getAnimals({int? farmId}) async {
    try {
      final token = await getToken();

      final url = farmId != null
          ? '$_baseUrl/animals?farm_id=$farmId'
          : '$_baseUrl/animals';

      developer.log('Fetching animals: $url', name: 'AuthService');

      final headers = {
        ..._headers,
        if (token != null) 'Authorization': 'Bearer $token',
      };

      final response = await http.get(Uri.parse(url), headers: headers);

      developer.log('Animals status: ${response.statusCode}',
          name: 'AuthService');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'],
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load animals.',
      };
    } catch (e, stack) {
      developer.log('getAnimals error: $e\n$stack', name: 'AuthService');
      return {'success': false, 'message': 'Connection error: ${e.toString()}'};
    }
  }

  static Future<Map<String, dynamic>> getAnimal(int animalId) async {
    try {
      final token = await getToken();
      final headers = {
        ..._headers,
        if (token != null) 'Authorization': 'Bearer $token',
      };

      final response = await http.get(
        Uri.parse('$_baseUrl/animals/$animalId'),
        headers: headers,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'],
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load animal details.',
      };
    } catch (e, stack) {
      developer.log('getAnimal error: $e\n$stack', name: 'AuthService');
      return {'success': false, 'message': 'Connection error: ${e.toString()}'};
    }
  }

  static Future<Map<String, dynamic>> getAnimalTypes() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/animal-types'),
        headers: _headers,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load animal types.',
        'data': [],
      };
    } catch (e) {
      developer.log('getAnimalTypes error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': []};
    }
  }

  static Future<Map<String, dynamic>> createAnimalType({
    required String name,
    String? description,
    bool status = true,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/animal-types'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'name': name.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          'status': status,
        }),
      );

      developer.log('createAnimalType status: ${response.statusCode}',
          name: 'AuthService');
      developer.log('createAnimalType body: ${response.body}',
          name: 'AuthService');

      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Animal type created successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create animal type.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('createAnimalType error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateAnimalType({
    required int id,
    required String name,
    String? description,
    bool status = true,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final response = await http.put(
        Uri.parse('$_baseUrl/animal-types/$id'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'name': name.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          'status': status,
        }),
      );

      developer.log('updateAnimalType status: ${response.statusCode}',
          name: 'AuthService');
      developer.log('updateAnimalType body: ${response.body}',
          name: 'AuthService');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Animal type updated successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update animal type.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('updateAnimalType error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteAnimalType(int id) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final response = await http.delete(
        Uri.parse('$_baseUrl/animal-types/$id'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Animal type deleted successfully',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to delete animal type.',
      };
    } catch (e) {
      developer.log('deleteAnimalType error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getBreeds() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/breeds'),
        headers: _headers,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load breeds.',
        'data': [],
      };
    } catch (e) {
      developer.log('getBreeds error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': []};
    }
  }

  static Future<Map<String, dynamic>> createBreed({
    required int animalTypeId,
    required String name,
    String? description,
    bool status = true,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/breeds'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'animal_type_id': animalTypeId,
          'name': name.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          'status': status,
        }),
      );

      developer.log('createBreed status: ${response.statusCode}',
          name: 'AuthService');
      developer.log('createBreed body: ${response.body}',
          name: 'AuthService');

      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Breed created successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create breed.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('createBreed error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateBreed({
    required int id,
    required int animalTypeId,
    required String name,
    String? description,
    bool status = true,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final response = await http.put(
        Uri.parse('$_baseUrl/breeds/$id'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'animal_type_id': animalTypeId,
          'name': name.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          'status': status,
        }),
      );

      developer.log('updateBreed status: ${response.statusCode}',
          name: 'AuthService');
      developer.log('updateBreed body: ${response.body}',
          name: 'AuthService');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Breed updated successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update breed.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('updateBreed error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteBreed(int id) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final response = await http.delete(
        Uri.parse('$_baseUrl/breeds/$id'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Breed deleted successfully',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to delete breed.',
      };
    } catch (e) {
      developer.log('deleteBreed error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }


  static Future<Map<String, dynamic>> deleteAnimal(int animalId) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final response = await http.delete(
        Uri.parse('$_baseUrl/animals/$animalId'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Animal deleted successfully.',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to delete animal.',
      };
    } catch (e) {
      developer.log('deleteAnimal error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ──────────────────────────────────────────────
  // Breeding Records API
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getBreedingRecords({int? farmId}) async {
    try {
      final token = await getToken();
      final url = farmId != null
          ? '$_baseUrl/breeding?farm_id=$farmId'
          : '$_baseUrl/breeding';

      developer.log('Fetching breeding records: $url', name: 'AuthService');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load breeding records.',
        'data': [],
      };
    } catch (e) {
      developer.log('getBreedingRecords error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': []};
    }
  }

  static Future<Map<String, dynamic>> getBreedingRecord(int id) async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/breeding/$id'),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load breeding record.',
      };
    } catch (e) {
      developer.log('getBreedingRecord error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> createBreedingRecord({
    required int farmId,
    required int femaleAnimalId,
    int? maleAnimalId,
    required String breedingDate,
    required String breedingMethod, // 'natural' or 'artificial_insemination'
    String? technicianName,
    String? semenCode,
    String? expectedHeatDate,
    String? pregnancyCheckDate,
    String result = 'pending', // 'pending', 'successful', 'unsuccessful'
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final body = <String, dynamic>{
        'farm_id': farmId,
        'female_animal_id': femaleAnimalId,
        'breeding_date': breedingDate,
        'breeding_method': breedingMethod,
        'result': result,
      };

      if (maleAnimalId != null) body['male_animal_id'] = maleAnimalId;
      if (technicianName != null && technicianName.trim().isNotEmpty) {
        body['technician_name'] = technicianName.trim();
      }
      if (semenCode != null && semenCode.trim().isNotEmpty) {
        body['semen_code'] = semenCode.trim();
      }
      if (expectedHeatDate != null && expectedHeatDate.isNotEmpty) {
        body['expected_heat_date'] = expectedHeatDate;
      }
      if (pregnancyCheckDate != null && pregnancyCheckDate.isNotEmpty) {
        body['pregnancy_check_date'] = pregnancyCheckDate;
      }
      if (notes != null && notes.trim().isNotEmpty) {
        body['notes'] = notes.trim();
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/breeding'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      developer.log('createBreedingRecord status: ${response.statusCode}',
          name: 'AuthService');
      developer.log('createBreedingRecord body: ${response.body}',
          name: 'AuthService');

      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Breeding record created successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create breeding record.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('createBreedingRecord error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateBreedingRecord({
    required int id,
    String? breedingDate,
    String? breedingMethod,
    String? technicianName,
    String? semenCode,
    String? expectedHeatDate,
    String? pregnancyCheckDate,
    String? result,
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final body = <String, dynamic>{};
      if (breedingDate != null) body['breeding_date'] = breedingDate;
      if (breedingMethod != null) body['breeding_method'] = breedingMethod;
      if (technicianName != null) body['technician_name'] = technicianName;
      if (semenCode != null) body['semen_code'] = semenCode;
      if (expectedHeatDate != null) {
        body['expected_heat_date'] = expectedHeatDate;
      }
      if (pregnancyCheckDate != null) {
        body['pregnancy_check_date'] = pregnancyCheckDate;
      }
      if (result != null) body['result'] = result;
      if (notes != null) body['notes'] = notes;

      final response = await http.put(
        Uri.parse('$_baseUrl/breeding/$id'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Breeding record updated successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update breeding record.',
      };
    } catch (e) {
      developer.log('updateBreedingRecord error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteBreedingRecord(int id) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final response = await http.delete(
        Uri.parse('$_baseUrl/breeding/$id'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Breeding record deleted successfully',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to delete breeding record.',
      };
    } catch (e) {
      developer.log('deleteBreedingRecord error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }



  // ──────────────────────────────────────────────
  // Health Records API
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getHealthRecords({int? farmId, int? animalId}) async {
    try {
      final token = await getToken();
      String url = '$_baseUrl/health';
      final params = <String>[];
      if (farmId != null) params.add('farm_id=$farmId');
      if (animalId != null) params.add('animal_id=$animalId');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      developer.log('Fetching health records: $url', name: 'AuthService');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load health records.',
        'data': [],
      };
    } catch (e) {
      developer.log('getHealthRecords error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': []};
    }
  }

  static Future<Map<String, dynamic>> getHealthRecord(int id) async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/health/$id'),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load health record.',
      };
    } catch (e) {
      developer.log('getHealthRecord error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> createHealthRecord({
    required int farmId,
    required int animalId,
    required String checkupDate,
    required String healthStatus, // 'healthy', 'sick', 'under_treatment', 'critical'
    String? symptoms,
    String? diagnosis,
    String? treatment,
    String? medicine,
    String? veterinarianName,
    String? nextCheckupDate,
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final body = <String, dynamic>{
        'farm_id': farmId,
        'animal_id': animalId,
        'checkup_date': checkupDate,
        'health_status': healthStatus,
      };

      if (symptoms != null && symptoms.trim().isNotEmpty) body['symptoms'] = symptoms.trim();
      if (diagnosis != null && diagnosis.trim().isNotEmpty) body['diagnosis'] = diagnosis.trim();
      if (treatment != null && treatment.trim().isNotEmpty) body['treatment'] = treatment.trim();
      if (medicine != null && medicine.trim().isNotEmpty) body['medicine'] = medicine.trim();
      if (veterinarianName != null && veterinarianName.trim().isNotEmpty) {
        body['veterinarian_name'] = veterinarianName.trim();
      }
      if (nextCheckupDate != null && nextCheckupDate.isNotEmpty) {
        body['next_checkup_date'] = nextCheckupDate;
      }
      if (notes != null && notes.trim().isNotEmpty) body['notes'] = notes.trim();

      final response = await http.post(
        Uri.parse('$_baseUrl/health'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      developer.log('createHealthRecord status: ${response.statusCode}', name: 'AuthService');
      developer.log('createHealthRecord body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Health record created successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create health record.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('createHealthRecord error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateHealthRecord({
    required int id,
    String? checkupDate,
    String? healthStatus,
    String? symptoms,
    String? diagnosis,
    String? treatment,
    String? medicine,
    String? veterinarianName,
    String? nextCheckupDate,
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final body = <String, dynamic>{};
      if (checkupDate != null) body['checkup_date'] = checkupDate;
      if (healthStatus != null) body['health_status'] = healthStatus;
      if (symptoms != null) body['symptoms'] = symptoms;
      if (diagnosis != null) body['diagnosis'] = diagnosis;
      if (treatment != null) body['treatment'] = treatment;
      if (medicine != null) body['medicine'] = medicine;
      if (veterinarianName != null) body['veterinarian_name'] = veterinarianName;
      if (nextCheckupDate != null) body['next_checkup_date'] = nextCheckupDate;
      if (notes != null) body['notes'] = notes;

      final response = await http.put(
        Uri.parse('$_baseUrl/health/$id'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Health record updated successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update health record.',
      };
    } catch (e) {
      developer.log('updateHealthRecord error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteHealthRecord(int id) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final response = await http.delete(
        Uri.parse('$_baseUrl/health/$id'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Health record deleted successfully',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to delete health record.',
      };
    } catch (e) {
      developer.log('deleteHealthRecord error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ──────────────────────────────────────────────
  // Vaccination Records API
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getVaccinations({int? farmId, int? animalId}) async {
    try {
      final token = await getToken();
      String url = '$_baseUrl/vaccinations';
      final params = <String>[];
      if (farmId != null) params.add('farm_id=$farmId');
      if (animalId != null) params.add('animal_id=$animalId');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      developer.log('Fetching vaccination records: $url', name: 'AuthService');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load vaccination records.',
        'data': [],
      };
    } catch (e) {
      developer.log('getVaccinations error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': []};
    }
  }

  static Future<Map<String, dynamic>> getVaccination(int id) async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/vaccinations/$id'),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load vaccination record.',
      };
    } catch (e) {
      developer.log('getVaccination error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> createVaccination({
    required int farmId,
    required int animalId,
    required String vaccineName,
    required String vaccinationDate,
    String? nextDueDate,
    String? dose,
    String? batchNumber,
    String? veterinarianName,
    dynamic cost,
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final body = <String, dynamic>{
        'farm_id': farmId,
        'animal_id': animalId,
        'vaccine_name': vaccineName.trim(),
        'vaccination_date': vaccinationDate,
      };

      if (nextDueDate != null && nextDueDate.trim().isNotEmpty) {
        body['next_due_date'] = nextDueDate.trim();
      }
      if (dose != null && dose.trim().isNotEmpty) {
        body['dose'] = dose.trim();
      }
      if (batchNumber != null && batchNumber.trim().isNotEmpty) {
        body['batch_number'] = batchNumber.trim();
      }
      if (veterinarianName != null && veterinarianName.trim().isNotEmpty) {
        body['veterinarian_name'] = veterinarianName.trim();
      }
      if (cost != null && cost.toString().trim().isNotEmpty) {
        body['cost'] = cost.toString().trim();
      }
      if (notes != null && notes.trim().isNotEmpty) {
        body['notes'] = notes.trim();
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/vaccinations'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      developer.log('createVaccination status: ${response.statusCode}', name: 'AuthService');
      developer.log('createVaccination body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Vaccination record created successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create vaccination record.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('createVaccination error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateVaccination({
    required int id,
    int? farmId,
    int? animalId,
    String? vaccineName,
    String? vaccinationDate,
    String? nextDueDate,
    String? dose,
    String? batchNumber,
    String? veterinarianName,
    dynamic cost,
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final body = <String, dynamic>{};
      if (farmId != null) body['farm_id'] = farmId;
      if (animalId != null) body['animal_id'] = animalId;
      if (vaccineName != null) body['vaccine_name'] = vaccineName.trim();
      if (vaccinationDate != null) body['vaccination_date'] = vaccinationDate;
      if (nextDueDate != null) body['next_due_date'] = nextDueDate;
      if (dose != null) body['dose'] = dose.trim();
      if (batchNumber != null) body['batch_number'] = batchNumber.trim();
      if (veterinarianName != null) body['veterinarian_name'] = veterinarianName.trim();
      if (cost != null) body['cost'] = cost.toString().trim();
      if (notes != null) body['notes'] = notes.trim();

      final response = await http.put(
        Uri.parse('$_baseUrl/vaccinations/$id'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Vaccination record updated successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update vaccination record.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('updateVaccination error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteVaccination(int id) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final response = await http.delete(
        Uri.parse('$_baseUrl/vaccinations/$id'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Vaccination record deleted successfully',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to delete vaccination record.',
      };
    } catch (e) {
      developer.log('deleteVaccination error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ──────────────────────────────────────────────
  // Feed Categories API
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getFeedCategories() async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/feed-categories'),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load feed categories.',
        'data': [],
      };
    } catch (e) {
      developer.log('getFeedCategories error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': []};
    }
  }

  static Future<Map<String, dynamic>> getFeedCategory(int id) async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/feed-categories/$id'),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load feed category.',
      };
    } catch (e) {
      developer.log('getFeedCategory error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> createFeedCategory({
    required String name,
    String? description,
    bool status = true,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final body = <String, dynamic>{
        'name': name.trim(),
        'status': status,
      };
      if (description != null && description.trim().isNotEmpty) {
        body['description'] = description.trim();
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/feed-categories'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      developer.log('createFeedCategory status: ${response.statusCode}', name: 'AuthService');
      developer.log('createFeedCategory body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Feed category created successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create feed category.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('createFeedCategory error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateFeedCategory({
    required int id,
    String? name,
    String? description,
    bool? status,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final body = <String, dynamic>{};
      if (name != null) body['name'] = name.trim();
      if (description != null) body['description'] = description.trim();
      if (status != null) body['status'] = status;

      final response = await http.put(
        Uri.parse('$_baseUrl/feed-categories/$id'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Feed category updated successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update feed category.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('updateFeedCategory error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteFeedCategory(int id) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final response = await http.delete(
        Uri.parse('$_baseUrl/feed-categories/$id'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Feed category deleted successfully',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to delete feed category.',
      };
    } catch (e) {
      developer.log('deleteFeedCategory error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ──────────────────────────────────────────────
  // Feeds API
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getFeeds({
    int? farmId,
    int? animalId,
    int? feedCategoryId,
  }) async {
    try {
      final token = await getToken();
      String url = '$_baseUrl/feeds';
      final params = <String>[];
      if (farmId != null) params.add('farm_id=$farmId');
      if (animalId != null) params.add('animal_id=$animalId');
      if (feedCategoryId != null) params.add('feed_category_id=$feedCategoryId');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      developer.log('Fetching feeds: $url', name: 'AuthService');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load feeds.',
        'data': [],
      };
    } catch (e) {
      developer.log('getFeeds error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': []};
    }
  }

  static Future<Map<String, dynamic>> getFeed(int id) async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/feeds/$id'),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load feed record.',
      };
    } catch (e) {
      developer.log('getFeed error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> createFeed({
    required int farmId,
    int? animalId,
    required int feedCategoryId,
    required String feedName,
    required dynamic quantity,
    String unit = 'kg',
    dynamic unitPrice,
    String? supplier,
    required String feedingDate,
    String? notes,
    dynamic totalCost,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final body = <String, dynamic>{
        'farm_id': farmId,
        'animal_id': animalId,
        'feed_category_id': feedCategoryId,
        'feed_name': feedName.trim(),
        'quantity': quantity.toString().trim(),
        'unit': unit.trim(),
        'feeding_date': feedingDate.trim(),
      };

      if (unitPrice != null && unitPrice.toString().trim().isNotEmpty) {
        body['unit_price'] = unitPrice.toString().trim();
      }
      if (supplier != null && supplier.trim().isNotEmpty) {
        body['supplier'] = supplier.trim();
      }
      if (notes != null && notes.trim().isNotEmpty) {
        body['notes'] = notes.trim();
      }
      if (totalCost != null && totalCost.toString().trim().isNotEmpty) {
        body['total_cost'] = totalCost.toString().trim();
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/feeds'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      developer.log('createFeed status: ${response.statusCode}', name: 'AuthService');
      developer.log('createFeed body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Feed record created successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create feed record.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('createFeed error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateFeed({
    required int id,
    int? farmId,
    int? animalId,
    int? feedCategoryId,
    String? feedName,
    dynamic quantity,
    String? unit,
    dynamic unitPrice,
    String? supplier,
    String? feedingDate,
    String? notes,
    dynamic totalCost,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final body = <String, dynamic>{};
      if (farmId != null) body['farm_id'] = farmId;
      body['animal_id'] = animalId; // Can be cleared to null
      if (feedCategoryId != null) body['feed_category_id'] = feedCategoryId;
      if (feedName != null) body['feed_name'] = feedName.trim();
      if (quantity != null) body['quantity'] = quantity.toString().trim();
      if (unit != null) body['unit'] = unit.trim();
      if (unitPrice != null) body['unit_price'] = unitPrice.toString().trim();
      if (supplier != null) body['supplier'] = supplier.trim();
      if (feedingDate != null) body['feeding_date'] = feedingDate.trim();
      if (notes != null) body['notes'] = notes.trim();
      if (totalCost != null) body['total_cost'] = totalCost.toString().trim();

      final response = await http.put(
        Uri.parse('$_baseUrl/feeds/$id'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Feed record updated successfully',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update feed record.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('updateFeed error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteFeed(int id) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated.'};
      }

      final response = await http.delete(
        Uri.parse('$_baseUrl/feeds/$id'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Feed record deleted successfully',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to delete feed record.',
      };
    } catch (e) {
      developer.log('deleteFeed error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ──────────────────────────────────────────────
  // Expenses API
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getExpenses({
    int? farmId,
    int? animalId,
    String? category,
  }) async {
    try {
      final token = await getToken();
      String url = '$_baseUrl/expenses';
      final params = <String>[];
      if (farmId != null) params.add('farm_id=$farmId');
      if (animalId != null) params.add('animal_id=$animalId');
      if (category != null) params.add('expense_category=$category');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'data': data['data']};
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load expenses.',
        'data': [],
      };
    } catch (e) {
      developer.log('getExpenses error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': []};
    }
  }

  static Future<Map<String, dynamic>> createExpense({
    required int farmId,
    int? animalId,
    required String expenseCategory,
    required String title,
    required String amount,
    required String expenseDate,
    String paymentMethod = 'cash',
    String? supplier,
    String? description,
    String? receiptNumber,
  }) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final body = <String, dynamic>{
        'farm_id': farmId,
        'expense_category': expenseCategory.trim(),
        'title': title.trim(),
        'amount': amount.trim(),
        'expense_date': expenseDate.trim(),
        'payment_method': paymentMethod,
      };
      if (animalId != null) body['animal_id'] = animalId;
      if (supplier != null && supplier.trim().isNotEmpty) body['supplier'] = supplier.trim();
      if (description != null && description.trim().isNotEmpty) body['description'] = description.trim();
      if (receiptNumber != null && receiptNumber.trim().isNotEmpty) body['receipt_number'] = receiptNumber.trim();

      final response = await http.post(
        Uri.parse('$_baseUrl/expenses'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
        body: jsonEncode(body),
      );

      developer.log('createExpense status: ${response.statusCode}', name: 'AuthService');
      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Expense created successfully',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create expense.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('createExpense error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateExpense({
    required int id,
    int? farmId,
    int? animalId,
    String? expenseCategory,
    String? title,
    String? amount,
    String? expenseDate,
    String? paymentMethod,
    String? supplier,
    String? description,
    String? receiptNumber,
  }) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final body = <String, dynamic>{};
      if (farmId != null) body['farm_id'] = farmId;
      body['animal_id'] = animalId;
      if (expenseCategory != null) body['expense_category'] = expenseCategory.trim();
      if (title != null) body['title'] = title.trim();
      if (amount != null) body['amount'] = amount.trim();
      if (expenseDate != null) body['expense_date'] = expenseDate.trim();
      if (paymentMethod != null) body['payment_method'] = paymentMethod;
      if (supplier != null) body['supplier'] = supplier.trim();
      if (description != null) body['description'] = description.trim();
      if (receiptNumber != null) body['receipt_number'] = receiptNumber.trim();

      final response = await http.put(
        Uri.parse('$_baseUrl/expenses/$id'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Expense updated successfully',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update expense.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('updateExpense error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteExpense(int id) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final response = await http.delete(
        Uri.parse('$_baseUrl/expenses/$id'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'message': data['message'] ?? 'Expense deleted successfully'};
      }
      return {'success': false, 'message': data['message'] ?? 'Failed to delete expense.'};
    } catch (e) {
      developer.log('deleteExpense error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ──────────────────────────────────────────────
  // Income API
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getIncomes({
    int? farmId,
    int? animalId,
    String? category,
  }) async {
    try {
      final token = await getToken();
      String url = '$_baseUrl/income';
      final params = <String>[];
      if (farmId != null) params.add('farm_id=$farmId');
      if (animalId != null) params.add('animal_id=$animalId');
      if (category != null) params.add('income_category=$category');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'data': data['data']};
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load income records.',
        'data': [],
      };
    } catch (e) {
      developer.log('getIncomes error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': []};
    }
  }

  static Future<Map<String, dynamic>> createIncome({
    required int farmId,
    int? animalId,
    required String incomeCategory,
    required String title,
    required String amount,
    required String incomeDate,
    String paymentMethod = 'cash',
    String? customerName,
    String? description,
    String? receiptNumber,
  }) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final body = <String, dynamic>{
        'farm_id': farmId,
        'income_category': incomeCategory.trim(),
        'title': title.trim(),
        'amount': amount.trim(),
        'income_date': incomeDate.trim(),
        'payment_method': paymentMethod,
      };
      if (animalId != null) body['animal_id'] = animalId;
      if (customerName != null && customerName.trim().isNotEmpty) body['customer_name'] = customerName.trim();
      if (description != null && description.trim().isNotEmpty) body['description'] = description.trim();
      if (receiptNumber != null && receiptNumber.trim().isNotEmpty) body['receipt_number'] = receiptNumber.trim();

      final response = await http.post(
        Uri.parse('$_baseUrl/income'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
        body: jsonEncode(body),
      );

      developer.log('createIncome status: ${response.statusCode}', name: 'AuthService');
      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Income created successfully',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create income.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('createIncome error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateIncome({
    required int id,
    int? farmId,
    int? animalId,
    String? incomeCategory,
    String? title,
    String? amount,
    String? incomeDate,
    String? paymentMethod,
    String? customerName,
    String? description,
    String? receiptNumber,
  }) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final body = <String, dynamic>{};
      if (farmId != null) body['farm_id'] = farmId;
      body['animal_id'] = animalId;
      if (incomeCategory != null) body['income_category'] = incomeCategory.trim();
      if (title != null) body['title'] = title.trim();
      if (amount != null) body['amount'] = amount.trim();
      if (incomeDate != null) body['income_date'] = incomeDate.trim();
      if (paymentMethod != null) body['payment_method'] = paymentMethod;
      if (customerName != null) body['customer_name'] = customerName.trim();
      if (description != null) body['description'] = description.trim();
      if (receiptNumber != null) body['receipt_number'] = receiptNumber.trim();

      final response = await http.put(
        Uri.parse('$_baseUrl/income/$id'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Income updated successfully',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update income.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('updateIncome error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteIncome(int id) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final response = await http.delete(
        Uri.parse('$_baseUrl/income/$id'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'message': data['message'] ?? 'Income deleted successfully'};
      }
      return {'success': false, 'message': data['message'] ?? 'Failed to delete income.'};
    } catch (e) {
      developer.log('deleteIncome error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ──────────────────────────────────────────────
  // Inventory API
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getInventory({int? farmId, String? category}) async {
    try {
      final token = await getToken();
      String url = '$_baseUrl/inventory';
      final params = <String>[];
      if (farmId != null) params.add('farm_id=$farmId');
      if (category != null) params.add('category=$category');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'data': data['data']};
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load inventory.',
        'data': [],
      };
    } catch (e) {
      developer.log('getInventory error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': []};
    }
  }

  static Future<Map<String, dynamic>> createInventoryItem({
    required int farmId,
    required String category,
    required String itemName,
    required String quantity,
    String unit = 'kg',
    String? minimumStock,
    String? minQuantity,
    String? unitPrice,
    String? supplier,
    String? location,
    String? lastRestockedDate,
    String? purchaseDate,
    String? expiryDate,
    String? description,
    dynamic status = 'in_stock',
  }) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final body = <String, dynamic>{
        'farm_id': farmId,
        'category': category.trim(),
        'item_name': itemName.trim(),
        'quantity': quantity.trim(),
        'unit': unit.trim(),
        'status': status,
      };
      final minQ = minQuantity ?? minimumStock;
      if (minQ != null && minQ.trim().isNotEmpty) {
        body['min_quantity'] = minQ.trim();
        body['minimum_stock'] = minQ.trim();
      }
      if (unitPrice != null && unitPrice.trim().isNotEmpty) body['unit_price'] = unitPrice.trim();
      if (supplier != null && supplier.trim().isNotEmpty) body['supplier'] = supplier.trim();
      if (location != null && location.trim().isNotEmpty) body['location'] = location.trim();
      final restocked = lastRestockedDate ?? purchaseDate;
      if (restocked != null && restocked.trim().isNotEmpty) {
        body['last_restocked_date'] = restocked.trim();
        body['purchase_date'] = restocked.trim();
      }
      if (expiryDate != null && expiryDate.trim().isNotEmpty) body['expiry_date'] = expiryDate.trim();
      if (description != null && description.trim().isNotEmpty) body['description'] = description.trim();

      final response = await http.post(
        Uri.parse('$_baseUrl/inventory'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
        body: jsonEncode(body),
      );

      developer.log('createInventory status: ${response.statusCode}', name: 'AuthService');
      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Inventory item created successfully',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create inventory item.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('createInventory error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateInventoryItem({
    required int id,
    int? farmId,
    String? category,
    String? itemName,
    String? quantity,
    String? unit,
    String? minimumStock,
    String? minQuantity,
    String? unitPrice,
    String? supplier,
    String? location,
    String? lastRestockedDate,
    String? purchaseDate,
    String? expiryDate,
    String? description,
    dynamic status,
  }) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final body = <String, dynamic>{};
      if (farmId != null) body['farm_id'] = farmId;
      if (category != null) body['category'] = category.trim();
      if (itemName != null) body['item_name'] = itemName.trim();
      if (quantity != null) body['quantity'] = quantity.trim();
      if (unit != null) body['unit'] = unit.trim();
      final minQ = minQuantity ?? minimumStock;
      if (minQ != null) {
        body['min_quantity'] = minQ.trim();
        body['minimum_stock'] = minQ.trim();
      }
      if (unitPrice != null) body['unit_price'] = unitPrice.trim();
      if (supplier != null) body['supplier'] = supplier.trim();
      if (location != null) body['location'] = location.trim();
      final restocked = lastRestockedDate ?? purchaseDate;
      if (restocked != null) {
        body['last_restocked_date'] = restocked.trim();
        body['purchase_date'] = restocked.trim();
      }
      if (expiryDate != null) body['expiry_date'] = expiryDate.trim();
      if (description != null) body['description'] = description.trim();
      if (status != null) body['status'] = status;

      final response = await http.put(
        Uri.parse('$_baseUrl/inventory/$id'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Inventory item updated successfully',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update inventory item.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('updateInventory error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteInventoryItem(int id) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final response = await http.delete(
        Uri.parse('$_baseUrl/inventory/$id'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'message': data['message'] ?? 'Item deleted successfully'};
      }
      return {'success': false, 'message': data['message'] ?? 'Failed to delete item.'};
    } catch (e) {
      developer.log('deleteInventory error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ──────────────────────────────────────────────
  // Milk Production API
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getMilkRecords({
    int? farmId,
    int? animalId,
    String? date,
  }) async {
    try {
      final token = await getToken();
      String url = '$_baseUrl/milk';
      final params = <String>[];
      if (farmId != null) params.add('farm_id=$farmId');
      if (animalId != null) params.add('animal_id=$animalId');
      if (date != null && date.trim().isNotEmpty) params.add('record_date=${date.trim()}');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'data': data['data']};
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load milk records.',
        'data': [],
      };
    } catch (e) {
      developer.log('getMilkRecords error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': []};
    }
  }

  static Future<Map<String, dynamic>> getMilkRecord(int id) async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/milk/$id'),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'data': data['data']};
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load milk record.',
      };
    } catch (e) {
      developer.log('getMilkRecord error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> createMilkRecord({
    required int farmId,
    required int animalId,
    required String recordDate,
    required double morningQuantity,
    required double eveningQuantity,
    String milkType = 'animal',
    double? fatPercentage,
    double? snfPercentage,
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final body = <String, dynamic>{
        'farm_id': farmId,
        'animal_id': animalId,
        'milk_type': milkType,
        'record_date': recordDate.trim(),
        'morning_quantity': morningQuantity,
        'evening_quantity': eveningQuantity,
      };
      if (fatPercentage != null) body['fat_percentage'] = fatPercentage;
      if (snfPercentage != null) body['snf_percentage'] = snfPercentage;
      if (notes != null && notes.trim().isNotEmpty) body['notes'] = notes.trim();

      final response = await http.post(
        Uri.parse('$_baseUrl/milk'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
        body: jsonEncode(body),
      );

      developer.log('createMilkRecord status: ${response.statusCode}', name: 'AuthService');
      developer.log('createMilkRecord body: ${response.body}', name: 'AuthService');
      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Milk record created successfully',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create milk record.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('createMilkRecord error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateMilkRecord({
    required int id,
    int? farmId,
    int? animalId,
    String? milkType,
    String? recordDate,
    double? morningQuantity,
    double? eveningQuantity,
    double? fatPercentage,
    double? snfPercentage,
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final body = <String, dynamic>{};
      if (farmId != null) body['farm_id'] = farmId;
      if (animalId != null) body['animal_id'] = animalId;
      if (milkType != null) body['milk_type'] = milkType;
      if (recordDate != null) body['record_date'] = recordDate.trim();
      if (morningQuantity != null) body['morning_quantity'] = morningQuantity;
      if (eveningQuantity != null) body['evening_quantity'] = eveningQuantity;
      if (fatPercentage != null) body['fat_percentage'] = fatPercentage;
      if (snfPercentage != null) body['snf_percentage'] = snfPercentage;
      if (notes != null) body['notes'] = notes.trim();

      final response = await http.put(
        Uri.parse('$_baseUrl/milk/$id'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Milk record updated successfully',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update milk record.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('updateMilkRecord error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteMilkRecord(int id) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final response = await http.delete(
        Uri.parse('$_baseUrl/milk/$id'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'message': data['message'] ?? 'Milk record deleted successfully'};
      }
      return {'success': false, 'message': data['message'] ?? 'Failed to delete milk record.'};
    } catch (e) {
      developer.log('deleteMilkRecord error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getMilkReport({
    String? from,
    String? to,
    int? farmId,
    int? animalId,
  }) async {
    try {
      final token = await getToken();
      String url = '$_baseUrl/reports/milk';
      final params = <String>[];
      if (from != null && from.trim().isNotEmpty) params.add('from=${from.trim()}');
      if (to != null && to.trim().isNotEmpty) params.add('to=${to.trim()}');
      if (farmId != null) params.add('farm_id=$farmId');
      if (animalId != null) params.add('animal_id=$animalId');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      developer.log('getMilkReport fetching: $url', name: 'AuthService');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      developer.log('getMilkReport status: ${response.statusCode}', name: 'AuthService');
      developer.log('getMilkReport body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'],
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load milk report.',
        'data': null,
      };
    } catch (e) {
      developer.log('getMilkReport error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': null};
    }
  }

  // ──────────────────────────────────────────────
  // Laborers API
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getLaborers({
    int? farmId,
    String? status,
  }) async {
    try {
      final token = await getToken();
      String url = '$_baseUrl/laborers';
      final params = <String>[];
      if (farmId != null) params.add('farm_id=$farmId');
      if (status != null && status.trim().isNotEmpty) params.add('status=${status.trim()}');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'data': data['data']};
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load laborers.',
        'data': [],
      };
    } catch (e) {
      developer.log('getLaborers error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': []};
    }
  }

  static Future<Map<String, dynamic>> getLaborer(int id) async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/laborers/$id'),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'data': data['data']};
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load laborer details.',
      };
    } catch (e) {
      developer.log('getLaborer error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> createLaborer({
    required int farmId,
    required String name,
    String? phone,
    String? email,
    String? gender,
    String? joiningDate,
    String? employmentType,
    double? dailyWage,
    double? monthlySalary,
    String? address,
    String status = 'active',
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final body = <String, dynamic>{
        'farm_id': farmId,
        'name': name.trim(),
        'status': status.trim(),
      };
      if (phone != null && phone.trim().isNotEmpty) body['phone'] = phone.trim();
      if (email != null && email.trim().isNotEmpty) body['email'] = email.trim();
      if (gender != null && gender.trim().isNotEmpty) body['gender'] = gender.trim();
      if (joiningDate != null && joiningDate.trim().isNotEmpty) body['joining_date'] = joiningDate.trim();
      if (employmentType != null && employmentType.trim().isNotEmpty) body['employment_type'] = employmentType.trim();
      if (dailyWage != null) body['daily_wage'] = dailyWage;
      if (monthlySalary != null) body['monthly_salary'] = monthlySalary;
      if (address != null && address.trim().isNotEmpty) body['address'] = address.trim();
      if (notes != null && notes.trim().isNotEmpty) body['notes'] = notes.trim();

      final response = await http.post(
        Uri.parse('$_baseUrl/laborers'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
        body: jsonEncode(body),
      );

      developer.log('createLaborer status: ${response.statusCode}', name: 'AuthService');
      developer.log('createLaborer body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Laborer created successfully',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create laborer.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('createLaborer error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateLaborer({
    required int id,
    int? farmId,
    String? name,
    String? phone,
    String? email,
    String? gender,
    String? joiningDate,
    String? employmentType,
    double? dailyWage,
    double? monthlySalary,
    String? address,
    String? status,
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final body = <String, dynamic>{};
      if (farmId != null) body['farm_id'] = farmId;
      if (name != null) body['name'] = name.trim();
      if (phone != null) body['phone'] = phone.trim();
      if (email != null) body['email'] = email.trim();
      if (gender != null) body['gender'] = gender.trim();
      if (joiningDate != null) body['joining_date'] = joiningDate.trim();
      if (employmentType != null) body['employment_type'] = employmentType.trim();
      if (dailyWage != null) body['daily_wage'] = dailyWage;
      if (monthlySalary != null) body['monthly_salary'] = monthlySalary;
      if (address != null) body['address'] = address.trim();
      if (status != null) body['status'] = status.trim();
      if (notes != null) body['notes'] = notes.trim();

      final response = await http.put(
        Uri.parse('$_baseUrl/laborers/$id'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Laborer updated successfully',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update laborer.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('updateLaborer error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteLaborer(int id) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final response = await http.delete(
        Uri.parse('$_baseUrl/laborers/$id'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'message': data['message'] ?? 'Laborer deleted successfully'};
      }
      return {'success': false, 'message': data['message'] ?? 'Failed to delete laborer.'};
    } catch (e) {
      developer.log('deleteLaborer error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ──────────────────────────────────────────────
  // Labor Attendance API
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getLaborAttendance({
    int? farmId,
    int? laborerId,
    String? date,
  }) async {
    try {
      final token = await getToken();
      String url = '$_baseUrl/labor-attendance';
      final params = <String>[];
      if (farmId != null) params.add('farm_id=$farmId');
      if (laborerId != null) params.add('laborer_id=$laborerId');
      if (date != null && date.trim().isNotEmpty) params.add('attendance_date=${date.trim()}');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'data': data['data']};
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load attendance records.',
        'data': [],
      };
    } catch (e) {
      developer.log('getLaborAttendance error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': []};
    }
  }

  static Future<Map<String, dynamic>> markLaborAttendance({
    required int farmId,
    required int laborerId,
    required String attendanceDate,
    required String status,
    double hoursWorked = 8.0,
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final body = <String, dynamic>{
        'farm_id': farmId,
        'laborer_id': laborerId,
        'attendance_date': attendanceDate.trim(),
        'status': status.trim(),
        'hours_worked': hoursWorked,
      };
      if (notes != null && notes.trim().isNotEmpty) body['notes'] = notes.trim();

      final response = await http.post(
        Uri.parse('$_baseUrl/labor-attendance'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
        body: jsonEncode(body),
      );

      developer.log('markLaborAttendance status: ${response.statusCode}', name: 'AuthService');
      developer.log('markLaborAttendance body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Attendance marked successfully',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to mark attendance.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('markLaborAttendance error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateLaborAttendance({
    required int id,
    int? farmId,
    int? laborerId,
    String? attendanceDate,
    String? status,
    double? hoursWorked,
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final body = <String, dynamic>{};
      if (farmId != null) body['farm_id'] = farmId;
      if (laborerId != null) body['laborer_id'] = laborerId;
      if (attendanceDate != null) body['attendance_date'] = attendanceDate.trim();
      if (status != null) body['status'] = status.trim();
      if (hoursWorked != null) body['hours_worked'] = hoursWorked;
      if (notes != null) body['notes'] = notes.trim();

      final response = await http.put(
        Uri.parse('$_baseUrl/labor-attendance/$id'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Attendance updated successfully',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update attendance.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('updateLaborAttendance error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteLaborAttendance(int id) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final response = await http.delete(
        Uri.parse('$_baseUrl/labor-attendance/$id'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'message': data['message'] ?? 'Attendance deleted successfully'};
      }
      return {'success': false, 'message': data['message'] ?? 'Failed to delete attendance.'};
    } catch (e) {
      developer.log('deleteLaborAttendance error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ──────────────────────────────────────────────
  // Labor Salaries API
  // ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getLaborSalaries({
    int? farmId,
    int? laborerId,
    String? salaryMonth,
    String? paymentStatus,
  }) async {
    try {
      final token = await getToken();
      String url = '$_baseUrl/labor-salaries';
      final params = <String>[];
      if (farmId != null) params.add('farm_id=$farmId');
      if (laborerId != null) params.add('laborer_id=$laborerId');
      if (salaryMonth != null && salaryMonth.trim().isNotEmpty) {
        params.add('salary_month=${salaryMonth.trim()}');
      }
      if (paymentStatus != null && paymentStatus.trim().isNotEmpty) {
        params.add('payment_status=${paymentStatus.trim()}');
      }
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'data': data['data']};
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load labor salaries.',
        'data': [],
      };
    } catch (e) {
      developer.log('getLaborSalaries error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': []};
    }
  }

  static Future<Map<String, dynamic>> getLaborSalary(int id) async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/labor-salaries/$id'),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'data': data['data']};
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load labor salary.',
      };
    } catch (e) {
      developer.log('getLaborSalary error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> createLaborSalary({
    required int farmId,
    required int laborerId,
    required String salaryMonth,
    required double basicSalary,
    double? attendanceDays,
    double overtimeAmount = 0.0,
    double bonus = 0.0,
    double deduction = 0.0,
    double advanceDeduction = 0.0,
    String paymentStatus = 'pending',
    String? paymentDate,
    String? paymentMethod,
    String? referenceNumber,
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final body = <String, dynamic>{
        'farm_id': farmId,
        'laborer_id': laborerId,
        'salary_month': salaryMonth.trim(),
        'basic_salary': basicSalary,
        'payment_status': paymentStatus.trim(),
      };
      if (attendanceDays != null) body['attendance_days'] = attendanceDays;
      body['overtime_amount'] = overtimeAmount;
      body['bonus'] = bonus;
      body['deduction'] = deduction;
      body['advance_deduction'] = advanceDeduction;
      if (paymentDate != null && paymentDate.trim().isNotEmpty) body['payment_date'] = paymentDate.trim();
      if (paymentMethod != null && paymentMethod.trim().isNotEmpty) body['payment_method'] = paymentMethod.trim();
      if (referenceNumber != null && referenceNumber.trim().isNotEmpty) body['reference_number'] = referenceNumber.trim();
      if (notes != null && notes.trim().isNotEmpty) body['notes'] = notes.trim();

      final response = await http.post(
        Uri.parse('$_baseUrl/labor-salaries'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
        body: jsonEncode(body),
      );

      developer.log('createLaborSalary status: ${response.statusCode}', name: 'AuthService');
      developer.log('createLaborSalary body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Labor salary created successfully',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create labor salary.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('createLaborSalary error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateLaborSalary({
    required int id,
    int? farmId,
    int? laborerId,
    String? salaryMonth,
    double? basicSalary,
    double? attendanceDays,
    double? overtimeAmount,
    double? bonus,
    double? deduction,
    double? advanceDeduction,
    String? paymentStatus,
    String? paymentDate,
    String? paymentMethod,
    String? referenceNumber,
    String? notes,
  }) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final body = <String, dynamic>{};
      if (farmId != null) body['farm_id'] = farmId;
      if (laborerId != null) body['laborer_id'] = laborerId;
      if (salaryMonth != null) body['salary_month'] = salaryMonth.trim();
      if (basicSalary != null) body['basic_salary'] = basicSalary;
      if (attendanceDays != null) body['attendance_days'] = attendanceDays;
      if (overtimeAmount != null) body['overtime_amount'] = overtimeAmount;
      if (bonus != null) body['bonus'] = bonus;
      if (deduction != null) body['deduction'] = deduction;
      if (advanceDeduction != null) body['advance_deduction'] = advanceDeduction;
      if (paymentStatus != null) body['payment_status'] = paymentStatus.trim();
      if (paymentDate != null) body['payment_date'] = paymentDate.trim();
      if (paymentMethod != null) body['payment_method'] = paymentMethod.trim();
      if (referenceNumber != null) body['reference_number'] = referenceNumber.trim();
      if (notes != null) body['notes'] = notes.trim();

      final response = await http.put(
        Uri.parse('$_baseUrl/labor-salaries/$id'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Labor salary updated successfully',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update labor salary.',
        'errors': data['errors'],
      };
    } catch (e) {
      developer.log('updateLaborSalary error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteLaborSalary(int id) async {
    try {
      final token = await getToken();
      if (token == null) return {'success': false, 'message': 'Not authenticated.'};

      final response = await http.delete(
        Uri.parse('$_baseUrl/labor-salaries/$id'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'message': data['message'] ?? 'Labor salary deleted successfully'};
      }
      return {'success': false, 'message': data['message'] ?? 'Failed to delete labor salary.'};
    } catch (e) {
      developer.log('deleteLaborSalary error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getLaborerAdvanceSummary(int laborerId) async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/laborers/$laborerId/advance-summary'),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      developer.log('getLaborerAdvanceSummary status: ${response.statusCode}', name: 'AuthService');
      developer.log('getLaborerAdvanceSummary body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'],
          'message': data['message'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load advance summary.',
        'data': null,
      };
    } catch (e) {
      developer.log('getLaborerAdvanceSummary error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': null};
    }
  }

  static Future<Map<String, dynamic>> getLaborExpenseReport({
    String? from,
    String? to,
    int? farmId,
  }) async {
    try {
      final token = await getToken();
      String url = '$_baseUrl/reports/labor/expense';
      final params = <String>[];
      if (from != null && from.trim().isNotEmpty) params.add('from=${from.trim()}');
      if (to != null && to.trim().isNotEmpty) params.add('to=${to.trim()}');
      if (farmId != null) params.add('farm_id=$farmId');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      developer.log('getLaborExpenseReport fetching: $url', name: 'AuthService');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          ..._headers,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      developer.log('getLaborExpenseReport status: ${response.statusCode}', name: 'AuthService');
      developer.log('getLaborExpenseReport body: ${response.body}', name: 'AuthService');

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'],
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load labor expense report.',
        'data': null,
      };
    } catch (e) {
      developer.log('getLaborExpenseReport error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': null};
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Animal Gallery
  // ──────────────────────────────────────────────────────────────────────────

  /// GET /api/animal-gallery?animal_id=X  or  ?farm_id=Y
  static Future<Map<String, dynamic>> getAnimalGallery({
    int? animalId,
    int? farmId,
  }) async {
    try {
      final token = await getToken();
      final params = <String>[];
      if (animalId != null) params.add('animal_id=$animalId');
      if (farmId != null) params.add('farm_id=$farmId');
      final url = '$_baseUrl/animal-gallery${params.isNotEmpty ? '?${params.join('&')}' : ''}';
      developer.log('getAnimalGallery: $url', name: 'AuthService');
      final response = await http.get(
        Uri.parse(url),
        headers: {..._headers, if (token != null) 'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'data': data['data']};
      }
      return {'success': false, 'message': data['message'] ?? 'Failed to load gallery.', 'data': <dynamic>[]};
    } catch (e) {
      developer.log('getAnimalGallery error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': <dynamic>[]};
    }
  }

  /// DELETE /api/animal-gallery/{id}
  static Future<Map<String, dynamic>> deleteAnimalGalleryPhoto(int id) async {
    try {
      final token = await getToken();
      final response = await http.delete(
        Uri.parse('$_baseUrl/animal-gallery/$id'),
        headers: {..._headers, if (token != null) 'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'message': data['message'] ?? 'Deleted.'};
      }
      return {'success': false, 'message': data['message'] ?? 'Delete failed.'};
    } catch (e) {
      developer.log('deleteAnimalGalleryPhoto error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  /// POST /api/animal-gallery — multipart file upload
  static Future<Map<String, dynamic>> uploadAnimalGalleryPhoto({
    required int animalId,
    required List<int> imageBytes,
    required String fileName,
    String? caption,
  }) async {
    try {
      final token = await getToken();
      final uri = Uri.parse('$_baseUrl/animal-gallery');
      final req = http.MultipartRequest('POST', uri);
      if (token != null) req.headers['Authorization'] = 'Bearer $token';
      req.fields['animal_id'] = animalId.toString();
      if (caption != null && caption.trim().isNotEmpty) {
        req.fields['caption'] = caption.trim();
      }
      req.files.add(http.MultipartFile.fromBytes(
        'image',
        imageBytes,
        filename: fileName,
      ));
      final streamed = await req.send();
      final body = await streamed.stream.bytesToString();
      final data = jsonDecode(body);
      if (streamed.statusCode == 200 || streamed.statusCode == 201) {
        return {'success': true, 'data': data['data'], 'message': data['message'] ?? 'Uploaded.'};
      }
      return {'success': false, 'message': data['message'] ?? 'Upload failed.'};
    } catch (e) {
      developer.log('uploadAnimalGalleryPhoto error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Farm Gallery
  // ──────────────────────────────────────────────────────────────────────────

  /// GET /api/farm-gallery?farm_id=X
  static Future<Map<String, dynamic>> getFarmGallery({int? farmId}) async {
    try {
      final token = await getToken();
      final url = '$_baseUrl/farm-gallery${farmId != null ? '?farm_id=$farmId' : ''}';
      developer.log('getFarmGallery: $url', name: 'AuthService');
      final response = await http.get(
        Uri.parse(url),
        headers: {..._headers, if (token != null) 'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'data': data['data']};
      }
      return {'success': false, 'message': data['message'] ?? 'Failed to load farm gallery.', 'data': <dynamic>[]};
    } catch (e) {
      developer.log('getFarmGallery error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString(), 'data': <dynamic>[]};
    }
  }

  /// DELETE /api/farm-gallery/{id}
  static Future<Map<String, dynamic>> deleteFarmGalleryPhoto(int id) async {
    try {
      final token = await getToken();
      final response = await http.delete(
        Uri.parse('$_baseUrl/farm-gallery/$id'),
        headers: {..._headers, if (token != null) 'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'message': data['message'] ?? 'Deleted.'};
      }
      return {'success': false, 'message': data['message'] ?? 'Delete failed.'};
    } catch (e) {
      developer.log('deleteFarmGalleryPhoto error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  /// POST /api/farm-gallery — multipart file upload
  static Future<Map<String, dynamic>> uploadFarmGalleryPhoto({
    required int farmId,
    required List<int> imageBytes,
    required String fileName,
    String? caption,
  }) async {
    try {
      final token = await getToken();
      final uri = Uri.parse('$_baseUrl/farm-gallery');
      final req = http.MultipartRequest('POST', uri);
      if (token != null) req.headers['Authorization'] = 'Bearer $token';
      req.fields['farm_id'] = farmId.toString();
      if (caption != null && caption.trim().isNotEmpty) {
        req.fields['caption'] = caption.trim();
      }
      req.files.add(http.MultipartFile.fromBytes(
        'image',
        imageBytes,
        filename: fileName,
      ));
      final streamed = await req.send();
      final body = await streamed.stream.bytesToString();
      final data = jsonDecode(body);
      if (streamed.statusCode == 200 || streamed.statusCode == 201) {
        return {'success': true, 'data': data['data'], 'message': data['message'] ?? 'Uploaded.'};
      }
      return {'success': false, 'message': data['message'] ?? 'Upload failed.'};
    } catch (e) {
      developer.log('uploadFarmGalleryPhoto error: $e', name: 'AuthService');
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  // ──────────────────────────────────────────────
  // Session helpers
  // ──────────────────────────────────────────────
  static Future<void> _saveSession(
      String token, Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(user));
  }

  static Future<void> saveUserLocally(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    final existingStr = prefs.getString(_userKey);
    Map<String, dynamic> merged = {};
    if (existingStr != null) {
      try {
        merged = Map<String, dynamic>.from(jsonDecode(existingStr) as Map);
      } catch (_) {}
    }
    merged.addAll(user);
    await prefs.setString(_userKey, jsonEncode(merged));
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString(_userKey);
    if (userStr == null) return null;
    return jsonDecode(userStr) as Map<String, dynamic>;
  }

  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}


