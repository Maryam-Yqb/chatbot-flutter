import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ChatbotBackendService {
  final String baseUrl;
  
  ChatbotBackendService({String? baseUrl}) 
      : baseUrl = baseUrl ?? 'http://localhost:8080';
  
  // Get base URL from storage or use default
  Future<String> getBaseUrl() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getString('api_base_url') ?? baseUrl;
    } catch (e) {
      return baseUrl;
    }
  }
  
  // Save base URL
  Future<void> setBaseUrl(String url) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('api_base_url', url);
    } catch (e) {
      print('Error saving base URL: $e');
    }
  }
  
  // Health check
  Future<bool> checkHealth() async {
    try {
      final url = await getBaseUrl();
      final response = await http.get(
        Uri.parse('$url/api/health'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
  
  // Send a message to the chatbot
  Future<ChatResponse> sendMessage(String message, String userId) async {
    try {
      final url = await getBaseUrl();
      final response = await http.post(
        Uri.parse('$url/api/chat'),
        headers: {
          'Content-Type': 'application/json',
          'X-User-Id': userId,
        },
        body: jsonEncode({
          'message': message,
        }),
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return ChatResponse(
            success: true,
            message: data['message'] ?? '',
            response: data['data']['response'] ?? '',
          );
        } else {
          return ChatResponse(
            success: false,
            message: data['error'] ?? 'Failed to get response',
          );
        }
      } else {
        final error = jsonDecode(response.body);
        return ChatResponse(
          success: false,
          message: error['error'] ?? 'Server error: ${response.statusCode}',
        );
      }
    } catch (e) {
      return ChatResponse(
        success: false,
        message: 'Connection error: ${e.toString()}',
      );
    }
  }
  
  // Get conversation history
  Future<List<ChatMessage>> getHistory(String userId, {int limit = 50}) async {
    try {
      final url = await getBaseUrl();
      final response = await http.get(
        Uri.parse('$url/api/history?userId=$userId&limit=$limit'),
        headers: {
          'X-User-Id': userId,
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          List<dynamic> messages = data['data'];
          return messages.map((msg) => ChatMessage.fromJson(msg)).toList();
        }
      }
      return [];
    } catch (e) {
      print('Error fetching history: $e');
      return [];
    }
  }
  
  // Clear conversation history
  Future<bool> clearHistory(String userId) async {
    try {
      final url = await getBaseUrl();
      final response = await http.delete(
        Uri.parse('$url/api/history/clear'),
        headers: {
          'X-User-Id': userId,
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['success'] ?? false;
      }
      return false;
    } catch (e) {
      print('Error clearing history: $e');
      return false;
    }
  }
  
  // Add custom response
  Future<bool> addCustomResponse(
    String userId,
    String keyword,
    String response,
  ) async {
    try {
      final url = await getBaseUrl();
      final httpResponse = await http.post(
        Uri.parse('$url/api/response'),
        headers: {
          'Content-Type': 'application/json',
          'X-User-Id': userId,
        },
        body: jsonEncode({
          'keyword': keyword,
          'response': response,
        }),
      ).timeout(const Duration(seconds: 10));
      
      if (httpResponse.statusCode == 200) {
        final data = jsonDecode(httpResponse.body);
        return data['success'] ?? false;
      }
      return false;
    } catch (e) {
      print('Error adding custom response: $e');
      return false;
    }
  }
  
  // Get statistics
  Future<ChatStatistics> getStatistics() async {
    try {
      final url = await getBaseUrl();
      final response = await http.get(
        Uri.parse('$url/api/statistics'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return ChatStatistics.fromJson(data['data']);
        }
      }
      return ChatStatistics(messageCount: 0, userMessageCount: 0, botMessageCount: 0);
    } catch (e) {
      print('Error fetching statistics: $e');
      return ChatStatistics(messageCount: 0, userMessageCount: 0, botMessageCount: 0);
    }
  }
  
  // Undo last message (not directly supported by API, but we can track locally)
  Future<bool> undoLastMessage(String userId) async {
    // Note: The backend doesn't have an undo endpoint
    // This would need to be implemented on the backend or handled client-side
    // For now, return false as it's not supported
    return false;
  }
  
  // Search conversation (not directly supported by API)
  List<ChatMessage> searchConversation(String keyword, List<ChatMessage> messages) {
    String lowerKeyword = keyword.toLowerCase();
    return messages.where((msg) {
      return msg.content.toLowerCase().contains(lowerKeyword);
    }).toList();
  }
  
  // Get recent messages
  List<ChatMessage> getRecentMessages(List<ChatMessage> allMessages, {int count = 10}) {
    if (allMessages.isEmpty) return [];
    int start = allMessages.length > count 
        ? allMessages.length - count 
        : 0;
    return allMessages.sublist(start);
  }
}

// Data models
class ChatResponse {
  final bool success;
  final String message;
  final String response;
  
  ChatResponse({
    required this.success,
    this.message = '',
    this.response = '',
  });
}

class ChatMessage {
  final String content;
  final String sender;
  final String timestamp;
  
  ChatMessage({
    required this.content,
    required this.sender,
    required this.timestamp,
  });
  
  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      content: json['content'] ?? '',
      sender: json['sender'] ?? '',
      timestamp: json['timestamp'] ?? '',
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'content': content,
      'sender': sender,
      'timestamp': timestamp,
    };
  }
}

class ChatStatistics {
  final int messageCount;
  final int userMessageCount;
  final int botMessageCount;
  
  ChatStatistics({
    required this.messageCount,
    required this.userMessageCount,
    required this.botMessageCount,
  });
  
  factory ChatStatistics.fromJson(Map<String, dynamic> json) {
    return ChatStatistics(
      messageCount: json['messageCount'] ?? 0,
      userMessageCount: json['userMessageCount'] ?? 0,
      botMessageCount: json['botMessageCount'] ?? 0,
    );
  }
}



