import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/ai/plant_ai_service.dart';

class LanguageManager extends ChangeNotifier {
  bool _isArabic = false;
  bool get isArabic => _isArabic;

  void toggleLanguage() {
    _isArabic = !_isArabic;
    notifyListeners();
  }
}

class HomeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Home Screen')),
      body: Center(child: Text('Home Screen (Mock)')),
    );
  }
}

class PlantPhotoUploadScreen extends StatefulWidget {
  @override
  _PlantPhotoUploadScreenState createState() => _PlantPhotoUploadScreenState();
}

class _PlantPhotoUploadScreenState extends State<PlantPhotoUploadScreen>
    with SingleTickerProviderStateMixin {
  final Color mainColor = Color(0xFF29C17E);
  final Color darkColor = Color(0xFF1A3A2A);
  final LanguageManager _languageManager = LanguageManager();

  final ImagePicker _picker = ImagePicker();
  final PlantAiService _aiService = PlantAiService();

  File? _selectedImage;
  bool _isAnalyzing = false;
  String? _errorMessage; // لعرض الإيرور الخاص بـ Other
  final TextEditingController _noteController = TextEditingController();

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _languageManager.addListener(_onLanguageChanged);
    _animController = AnimationController(vsync: this, duration: Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _languageManager.removeListener(_onLanguageChanged);
    _noteController.dispose();
    _animController.dispose();
    _aiService.dispose();
    super.dispose();
  }

  void _onLanguageChanged() => setState(() {});

  Future<void> _pickImage(ImageSource source) async {
    // حددنا أقصى عرض وطول بـ 800، وجودة 70% عشان نسرع المعالجة جداً من غير ما نأثر على دقة الموديل
    final pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 70,
    );

    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
        _errorMessage = null; // مسح الإيرور عند اختيار صورة جديدة
      });
    }
  }

  Future<void> _onAnalyze() async {
    if (_selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_languageManager.isArabic
            ? 'من فضلك أضف صورة أولاً'
            : 'Please add a photo first'),
        backgroundColor: mainColor,
      ));
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
    });

    Map<String, dynamic>? result = await _aiService.analyzePlant(_selectedImage!);

    setState(() {
      _isAnalyzing = false;
    });

    if (result != null) {
      if (result["type"] == "Other") {
        setState(() {
          _errorMessage = _languageManager.isArabic
              ? 'Error: This is not a supported leaf. Please upload a clear image of a Banana, Bean, Cucumber, or Wheat leaf.' // يمكن تعريبه لو أردت
              : 'Error: This is not a supported leaf. Please upload a clear image of a Banana, Bean, Cucumber, or Wheat leaf.';
        });
      } else {
        _showResultBottomSheet(result);
      }
    }
  }

  void _showResultBottomSheet(Map<String, dynamic> result) {
    bool isArabic = _languageManager.isArabic;
    String plantType = result["type"];
    String diseaseKey = result["key"];
    double confidence = result["confidence"];
    String confString = (confidence * 100).toStringAsFixed(1) + "%";

    String dName = isArabic ? result["ar_name"] : result["en_name"];
    String dTreatment = isArabic ? result["ar_treatment"] : result["en_treatment"];

    String displayPlantType = plantType;
    if (isArabic) {
      if (plantType == 'Banana') displayPlantType = 'موز (Banana)';
      if (plantType == 'Bean') displayPlantType = 'فاصوليا (Bean)';
      if (plantType == 'Cucumber') displayPlantType = 'خيار (Cucumber)';
      if (plantType == 'Wheat') displayPlantType = 'قمح (Wheat)';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Directionality(
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // مؤشر السحب
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                SizedBox(height: 20),

                // رأس النتيجة (النوع والثقة)
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: mainColor.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.eco, color: mainColor, size: 28),
                    ),
                    SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic ? 'نوع النبات' : 'Plant Type',
                          style: TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                        Text(
                          displayPlantType,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkColor),
                        ),
                      ],
                    ),
                    Spacer(),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: mainColor),
                      ),
                      child: Text(
                        isArabic ? 'الدقة: $confString' : 'Confidence: $confString',
                        style: TextStyle(color: mainColor, fontWeight: FontWeight.bold, fontSize: 13),
                        textDirection: TextDirection.ltr, // للحفاظ على شكل النسبة
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20),

                // الصورة المرفوعة
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(
                    _selectedImage!,
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                ),
                SizedBox(height: 20),

                // كارت التفاصيل
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: Offset(0, 4))
                      ]
                  ),
                  child: Column(
                    children: [
                      _buildDetailRow(
                        icon: Icons.local_florist_outlined,
                        label: isArabic ? 'اسم المرض' : 'Disease Name',
                        value: dName,
                      ),
                      Divider(height: 24, color: Colors.grey.shade200),
                      _buildDetailRow(
                        icon: Icons.healing_outlined,
                        label: isArabic ? 'العلاج' : 'Treatment',
                        value: dTreatment,
                      ),
                      Divider(height: 24, color: Colors.grey.shade200),
                      _buildDetailRow(
                        icon: Icons.tag,
                        label: isArabic ? 'الكود' : 'Key',
                        value: diseaseKey,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24),

                // زر تحليل صورة أخرى
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: mainColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      setState(() {
                        _selectedImage = null; // تفريغ الصورة للبدء من جديد
                      });
                    },
                    child: Text(
                      isArabic ? 'تحليل صورة أخرى' : 'Analyze Another',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow({required IconData icon, required String label, required String value}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: mainColor, size: 20),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: Colors.grey, fontSize: 12)),
              SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(color: darkColor, fontSize: 14, fontWeight: FontWeight.w600, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isArabic = _languageManager.isArabic;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Color(0xFFF5FAF7),
        appBar: _buildAppBar(isArabic),
        body: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 24, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderCard(isArabic),
                  SizedBox(height: 24),
                  _buildUploadArea(isArabic),
                  SizedBox(height: 20),
                  _buildOrDivider(isArabic),
                  SizedBox(height: 20),
                  _buildCameraButton(isArabic),
                  SizedBox(height: 28),
                  _buildNoteSection(isArabic),

                  // ظهور بوكس الإيرور هنا لو موجود (بنفس تصميم صورتك)
                  if (_errorMessage != null) ...[
                    SizedBox(height: 20),
                    Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: Colors.red.shade400),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(color: Colors.red.shade700, fontSize: 13, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  SizedBox(height: 32),
                  _isAnalyzing
                      ? Center(child: CircularProgressIndicator(color: mainColor))
                      : _buildAnalyzeButton(isArabic),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isArabic) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: Icon(isArabic ? Icons.arrow_forward : Icons.arrow_back, color: Colors.black87),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        TextButton(
          onPressed: () => _languageManager.toggleLanguage(),
          child: Text(
            isArabic ? 'EN' : 'AR',
            style: TextStyle(color: mainColor, fontWeight: FontWeight.bold),
          ),
        )
      ],
      title: Text(
        isArabic ? 'تحليل النبات' : 'Plant Analysis',
        style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18),
      ),
      centerTitle: true,
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: Colors.grey.shade200),
      ),
    );
  }

  Widget _buildHeaderCard(bool isArabic) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [darkColor, mainColor.withOpacity(0.85)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: mainColor.withOpacity(0.3), blurRadius: 14, offset: Offset(0, 5)),
        ],
      ),
      child: Row(
        children: [
          Text('📸', style: TextStyle(fontSize: 36)),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic ? 'أضف صورة نباتك' : 'Add Your Plant Photo',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 4),
                Text(
                  isArabic
                      ? 'سنحلل الصورة ونعطيك تقريراً شاملاً'
                      : 'We\'ll analyze it and give you a full report',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadArea(bool isArabic) {
    return GestureDetector(
      onTap: () => _pickImage(ImageSource.gallery),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 300),
        width: double.infinity,
        height: 240,
        decoration: BoxDecoration(
          color: _selectedImage != null ? mainColor.withOpacity(0.08) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _selectedImage != null ? mainColor : Colors.grey.shade300,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: Offset(0, 3)),
          ],
        ),
        child: _selectedImage != null ? _buildRealImagePreview(isArabic) : _buildUploadPlaceholder(isArabic),
      ),
    );
  }

  Widget _buildUploadPlaceholder(bool isArabic) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: mainColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.cloud_upload_outlined, color: mainColor, size: 32),
        ),
        SizedBox(height: 10),
        Text(
          isArabic ? 'ارفع صورة' : 'Upload Photo',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        SizedBox(height: 4),
        Text(
          isArabic ? 'أو' : 'or',
          style: TextStyle(fontSize: 13, color: Colors.grey[400]),
        ),
        SizedBox(height: 4),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: mainColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            isArabic ? 'اختر من المعرض' : 'Browse Gallery',
            style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildRealImagePreview(bool isArabic) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.file(
            _selectedImage!,
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          bottom: 12,
          left: 0, right: 0,
          child: Center(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isArabic ? 'اضغط لتغييرها' : 'Tap to change',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
        ),
        Positioned(
          top: 10,
          right: isArabic ? null : 10,
          left: isArabic ? 10 : null,
          child: GestureDetector(
            onTap: () => setState(() {
              _selectedImage = null;
              _errorMessage = null;
            }),
            child: Container(
              padding: EdgeInsets.all(6),
              decoration: BoxDecoration(color: Colors.red.shade400, shape: BoxShape.circle),
              child: Icon(Icons.close, color: Colors.white, size: 18),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrDivider(bool isArabic) {
    return Row(
      children: [
        Expanded(child: Divider(color: Colors.grey.shade300, thickness: 1)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            isArabic ? 'أو التقط صورة' : 'or take a photo',
            style: TextStyle(fontSize: 13, color: Colors.grey[400], fontWeight: FontWeight.w500),
          ),
        ),
        Expanded(child: Divider(color: Colors.grey.shade300, thickness: 1)),
      ],
    );
  }

  Widget _buildCameraButton(bool isArabic) {
    return GestureDetector(
      onTap: () => _pickImage(ImageSource.camera),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: mainColor.withOpacity(0.4), width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: Offset(0, 2))],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.camera_alt_rounded, color: mainColor, size: 22),
            SizedBox(width: 10),
            Text(
              isArabic ? 'التقط صورة بالكاميرا' : 'Take Photo with Camera',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: mainColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteSection(bool isArabic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isArabic ? 'ملاحظات (اختياري)' : 'Add Note (Optional)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200, width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: Offset(0, 2))],
          ),
          child: TextField(
            controller: _noteController,
            maxLines: 3,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            textAlign: isArabic ? TextAlign.right : TextAlign.left,
            decoration: InputDecoration(
              hintText: isArabic
                  ? 'اكتب ملاحظاتك هنا... مثلاً: أوراق صفراء، تربة جافة'
                  : 'Write notes here... e.g. yellow leaves, dry soil',
              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(16),
              prefixIcon: Padding(
                padding: EdgeInsets.only(top: 12, left: 12, right: 12),
                child: Icon(Icons.notes_rounded, color: Colors.grey[400], size: 20),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnalyzeButton(bool isArabic) {
    return GestureDetector(
      onTap: _onAnalyze,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [mainColor, Color(0xFF1A9E60)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: mainColor.withOpacity(0.45), blurRadius: 16, offset: Offset(0, 6)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.analytics_outlined, color: Colors.white, size: 22),
            SizedBox(width: 10),
            Text(
              isArabic ? 'تحليل النبات الآن' : 'Analyze Plant Now',
              style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}