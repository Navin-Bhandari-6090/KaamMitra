/// taskCompletePaymentId : 2
/// paymentAmount : 154
/// paymentDate : "2026-12-16T19:24:48.698449Z"
/// bookId : 5
/// paymentMethod : "Domestic"
/// paymentPhoto : "/uploads/provider-task-complete-payment/domestic/0fa00acbd8e04c4a8dbbfcb491578b82.jpg"
/// status : false

class ProTaskCompPayInfoModel {
  ProTaskCompPayInfoModel({
      num? taskCompletePaymentId, 
      num? paymentAmount, 
      String? paymentDate, 
      num? bookId, 
      String? paymentMethod, 
      String? paymentPhoto, 
      bool? status,}){
    _taskCompletePaymentId = taskCompletePaymentId;
    _paymentAmount = paymentAmount;
    _paymentDate = paymentDate;
    _bookId = bookId;
    _paymentMethod = paymentMethod;
    _paymentPhoto = paymentPhoto;
    _status = status;
}

  ProTaskCompPayInfoModel.fromJson(dynamic json) {
    _taskCompletePaymentId = json['taskCompletePaymentId'];
    _paymentAmount = json['paymentAmount'];
    _paymentDate = json['paymentDate'];
    _bookId = json['bookId'];
    _paymentMethod = json['paymentMethod'];
    _paymentPhoto = json['paymentPhoto'];
    _status = json['status'];
  }
  num? _taskCompletePaymentId;
  num? _paymentAmount;
  String? _paymentDate;
  num? _bookId;
  String? _paymentMethod;
  String? _paymentPhoto;
  bool? _status;
ProTaskCompPayInfoModel copyWith({  num? taskCompletePaymentId,
  num? paymentAmount,
  String? paymentDate,
  num? bookId,
  String? paymentMethod,
  String? paymentPhoto,
  bool? status,
}) => ProTaskCompPayInfoModel(  taskCompletePaymentId: taskCompletePaymentId ?? _taskCompletePaymentId,
  paymentAmount: paymentAmount ?? _paymentAmount,
  paymentDate: paymentDate ?? _paymentDate,
  bookId: bookId ?? _bookId,
  paymentMethod: paymentMethod ?? _paymentMethod,
  paymentPhoto: paymentPhoto ?? _paymentPhoto,
  status: status ?? _status,
);
  num? get taskCompletePaymentId => _taskCompletePaymentId;
  num? get paymentAmount => _paymentAmount;
  String? get paymentDate => _paymentDate;
  num? get bookId => _bookId;
  String? get paymentMethod => _paymentMethod;
  String? get paymentPhoto => _paymentPhoto;
  bool? get status => _status;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['taskCompletePaymentId'] = _taskCompletePaymentId;
    map['paymentAmount'] = _paymentAmount;
    map['paymentDate'] = _paymentDate;
    map['bookId'] = _bookId;
    map['paymentMethod'] = _paymentMethod;
    map['paymentPhoto'] = _paymentPhoto;
    map['status'] = _status;
    return map;
  }

}