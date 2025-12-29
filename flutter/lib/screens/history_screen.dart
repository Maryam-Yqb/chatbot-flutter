import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/chatbot_backend_service.dart';

class HistoryScreen extends StatefulWidget {
  final String userId;
  final ChatbotBackendService chatbotService;
  
  const HistoryScreen({
    Key? key,
    required this.userId,
    required this.chatbotService,
  }) : super(key: key);
  
  @override
  _HistoryScreenState createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<ChatMessage> _messages = [];
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _loadHistory();
  }
  
  Future<void> _loadHistory() async {
    final messages = await widget.chatbotService.getHistory(widget.userId);
    setState(() {
      _messages = messages;
      _isLoading = false;
    });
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
              const Color(0xFF6B46C1), // Deep purple
              const Color(0xFF7C3AED), // Purple
              const Color(0xFF8B5CF6), // Light purple
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // App Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                  color: const Color(0xFFFFF8F0).withOpacity(0.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.purple.withOpacity(0.2),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Color(0xFFFFF8F0)),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.history,
                      color: const Color(0xFFFFF8F0),
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Conversation History',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFFFF8F0),
                        ),
                      ),
                    ),
                    Text(
                      '${_messages.length} messages',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: const Color(0xFFFFF8F0).withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Messages List
              Expanded(
                child: _isLoading
                    ? Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(const Color(0xFFFFF8F0)),
                        ),
                      )
                    : _messages.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.history_outlined,
                                  size: 64,
                                  color: const Color(0xFFFFF8F0).withOpacity(0.7),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No conversation history',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    color: const Color(0xFFFFF8F0),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Start chatting to see history here',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: const Color(0xFFFFF8F0).withOpacity(0.9),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _messages.length,
                            itemBuilder: (context, index) {
                              final message = _messages[index];
                              final isUser = message.sender == 'user';
                              
                              return _buildMessageCard(message, isUser);
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildMessageCard(ChatMessage message, bool isUser) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8F0).withOpacity(isUser ? 0.95 : 0.3),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.purple.withOpacity(0.2),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8F0).withOpacity(0.4),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isUser ? Icons.person : Icons.smart_toy,
                color: isUser ? const Color(0xFF6B46C1) : const Color(0xFFFFF8F0),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isUser ? 'You' : 'ChatBot',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isUser ? const Color(0xFF6B46C1) : const Color(0xFFFFF8F0),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message.content,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      color: isUser ? const Color(0xFF6B46C1) : const Color(0xFFFFF8F0),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatTime(message.timestamp),
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: isUser
                          ? const Color(0xFF7C3AED).withOpacity(0.7)
                          : const Color(0xFFFFF8F0).withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  String _formatTime(String timestamp) {
    try {
      final dateTime = DateTime.parse(timestamp);
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return timestamp;
    }
  }
}

