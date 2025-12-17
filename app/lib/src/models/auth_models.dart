class LoginResponse {
  LoginResponse({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
    required this.deviceId,
    required this.expiresIn,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      user: User.fromJson(json['user'] as Map<String, dynamic>),
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      deviceId: json['device_id'] as String,
      expiresIn: (json['expires_in'] as num).toInt(),
    );
  }

  /// Create from SimpleJWT response format
  /// SimpleJWT returns: {"access": "...", "refresh": "..."}
  factory LoginResponse.fromSimpleJwt(
    Map<String, dynamic> json, {
    required String username,
    required String deviceName,
  }) {
    return LoginResponse(
      user: User(
        id: '', // Will be populated from token claims if needed
        username: username,
        email: '',
        fullName: '',
        company: Company(id: '', name: ''),
      ),
      accessToken: json['access'] as String,
      refreshToken: json['refresh'] as String,
      deviceId: deviceName, // Use device name as ID for SimpleJWT
      expiresIn: 43200, // 12 hours default from Django settings
    );
  }

  /// Create from SimpleJWT refresh response
  factory LoginResponse.fromRefresh(Map<String, dynamic> json) {
    return LoginResponse(
      user: User(
        id: '',
        username: '',
        email: '',
        fullName: '',
        company: Company(id: '', name: ''),
      ),
      accessToken: json['access'] as String,
      refreshToken: json['refresh'] as String? ?? '',
      deviceId: '',
      expiresIn: 43200,
    );
  }

  Map<String, dynamic> toJson() => {
        'user': user.toJson(),
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'device_id': deviceId,
        'expires_in': expiresIn,
      };

  final User user;
  final String accessToken;
  final String refreshToken;
  final String deviceId;
  final int expiresIn;
}

class User {
  User({required this.id, required this.username, required this.email, required this.fullName, required this.company});

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      username: json['username'] as String,
      email: json['email'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      company: Company.fromJson(json['company'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'full_name': fullName,
        'company': company.toJson(),
      };

  final String id;
  final String username;
  final String email;
  final String fullName;
  final Company company;
}

class Company {
  Company({required this.id, required this.name});

  factory Company.fromJson(Map<String, dynamic> json) {
    return Company(
      id: json['id'] as String,
      name: json['name'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
      };

  final String id;
  final String name;
}

class CaptureSessionStatus {
  CaptureSessionStatus({required this.sessionId, required this.status, this.claimedByDeviceId, this.expiresAt, this.result});

  factory CaptureSessionStatus.fromJson(Map<String, dynamic> json) {
    return CaptureSessionStatus(
      sessionId: json['session_id'] as String,
      status: json['status'] as String,
      claimedByDeviceId: json['claimed_by_device_id'] as String?,
      expiresAt: json['expires_at'] as String?,
      result: json['result'] == null ? null : ExtractionResult.fromJson(json['result'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() => {
        'session_id': sessionId,
        'status': status,
        'claimed_by_device_id': claimedByDeviceId,
        'expires_at': expiresAt,
        'result': result?.toJson(),
      };

  final String sessionId;
  final String status;
  final String? claimedByDeviceId;
  final String? expiresAt;
  final ExtractionResult? result;
}

class ExtractionResult {
  ExtractionResult({required this.documentType, required this.overallConfidence, required this.fields});

  factory ExtractionResult.fromJson(Map<String, dynamic> json) {
    final fieldsJson = json['fields'] as Map<String, dynamic>? ?? {};
    return ExtractionResult(
      documentType: json['document_type'] as String,
      overallConfidence: (json['overall_confidence'] as num).toDouble(),
      fields: fieldsJson.map((key, value) => MapEntry(key, ExtractedField.fromJson(value as Map<String, dynamic>))),
    );
  }

  Map<String, dynamic> toJson() => {
        'document_type': documentType,
        'overall_confidence': overallConfidence,
        'fields': fields.map((k, v) => MapEntry(k, v.toJson())),
      };

  final String documentType;
  final double overallConfidence;
  final Map<String, ExtractedField> fields;
}

class ExtractedField {
  ExtractedField({required this.value, required this.confidence});

  factory ExtractedField.fromJson(Map<String, dynamic> json) {
    return ExtractedField(
      value: json['value']?.toString() ?? '',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'value': value,
        'confidence': confidence,
      };

  final String value;
  final double confidence;
}

class UploadResponse {
  UploadResponse({required this.sessionId, required this.documentId, required this.status, required this.pageCount, required this.uploadedAt});

  factory UploadResponse.fromJson(Map<String, dynamic> json) {
    return UploadResponse(
      sessionId: json['session_id'] as String,
      documentId: json['document_id'] as String,
      status: json['status'] as String,
      pageCount: (json['page_count'] as num).toInt(),
      uploadedAt: json['uploaded_at'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'session_id': sessionId,
        'document_id': documentId,
        'status': status,
        'page_count': pageCount,
        'uploaded_at': uploadedAt,
      };

  final String sessionId;
  final String documentId;
  final String status;
  final int pageCount;
  final String uploadedAt;
}
