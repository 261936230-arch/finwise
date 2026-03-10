import 'chatbot_intents.dart';

class ChatBotState {
  ChatIntent? pendingIntent;
  Map<String, dynamic> pendingData = {};

  void reset() {
    pendingIntent = null;
    pendingData.clear();
  }
}
