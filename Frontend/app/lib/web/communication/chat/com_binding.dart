import 'package:get/get.dart';

import '../../../state management/getx/communication/video_call_getx.dart';
import '../../communi_services/services.dart';



class CommunicationBinding extends Bindings {
  @override
  void dependencies() {
    try {
      if (!Get.isRegistered<SignalRService>()) {
        Get.put(SignalRService(), permanent: true);
      }
      // Creates the call listener now, so incoming calls work on every screen.
      VideoCallGetx.Ensure();
    }catch(obj){
      return;
    }
  }
}