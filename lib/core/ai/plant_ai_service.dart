import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'model_config.dart';

class PlantAiService {
  Interpreter? _interpreter;

  final Map<String, Map<String, dynamic>> bananaInfo = {
    "healthy": {
      "en": {"name": "Healthy", "treatment": "Banana leaves are 100% healthy. Status: Excellent."},
      "ar": {"name": "سليمة", "treatment": "أوراق الموز سليمة 100% — الحالة ممتازة."}
    },
    "sigatoka": {
      "en": {"name": "Black Sigatoka", "treatment": "Treatment: Mancozeb + good ventilation."},
      "ar": {"name": "السيجاتوكا السوداء", "treatment": "العلاج: مانكوزيب + تحسين التهوية وتقليل الرطوبة."}
    },
    "cordana": {
      "en": {"name": "Cordana Leaf Spot", "treatment": "Treatment: Copper oxychloride."},
      "ar": {"name": "تبقع كوردانا", "treatment": "العلاج: أوكسي كلوريد النحاس."}
    },
    "pestalotiopsis": {
      "en": {"name": "Pestalotiopsis", "treatment": "Treatment: Propiconazole + ventilation."},
      "ar": {"name": "بيستالوتيوبسيس", "treatment": "العلاج: بروبيكونازول + تهوية جيدة."}
    },
  };

  final Map<String, Map<String, dynamic>> beanInfo = {
    "angular_leaf_spot": {
      "en": {"name": "Angular Leaf Spot", "treatment": "Remove infected leaves, avoid overhead irrigation, and use a suitable fungicide if needed."},
      "ar": {"name": "تبقع زاوي", "treatment": "أزل الأوراق المصابة، تجنب الري بالرش، واستخدم مبيدًا فطريًا مناسبًا عند الحاجة."}
    },
    "bean_rust": {
      "en": {"name": "Bean Rust", "treatment": "Improve air circulation, remove severely infected leaves, and consider sulfur/copper-based fungicides."},
      "ar": {"name": "صدأ الفاصوليا", "treatment": "حسّن التهوية، أزل الأوراق المصابة بشدة، ويمكن استخدام مبيدات كبريتية/نحاسية."}
    },
    "healthy": {
      "en": {"name": "Healthy", "treatment": "No treatment needed. Maintain good watering and balanced nutrition."},
      "ar": {"name": "سليمة", "treatment": "لا يحتاج علاج. استمر في الري المنتظم والتسميد المتوازن."}
    },
  };

  final Map<String, Map<String, dynamic>> cucumberInfo = {
    "Downy Mildew": {
      "en": {"name": "Downy Mildew", "treatment": "Reduce humidity, improve air circulation, and use copper-based fungicides."},
      "ar": {"name": "بياض زغبي", "treatment": "يُفضل تقليل الرطوبة، تحسين التهوية، واستخدام مبيدات فطرية نحاسية."}
    },
    "Healthy Leaf": {
      "en": {"name": "Healthy Leaf", "treatment": "Plant is healthy! Keep up the regular watering."},
      "ar": {"name": "ورقة سليمة", "treatment": "النبات بصحة جيدة! استمر في العناية المعتادة."}
    },
    "Powdery Mildew": {
      "en": {"name": "Powdery Mildew", "treatment": "Use Neem oil or sulfur fungicides. Remove heavily infected leaves."},
      "ar": {"name": "بياض دقيقي", "treatment": "استخدم زيت النيم أو الكبريت، وتخلص من الأوراق المصابة بشدة."}
    }
  };

  final Map<String, Map<String, dynamic>> wheatInfo = {
    "Crown and Root Rot": {
      "en": {"name": "Crown and Root Rot", "treatment": "Use healthy seeds, improve drainage, rotate crops, and avoid waterlogging."},
      "ar": {"name": "عفن التاج والجذور", "treatment": "استخدم تقاوي سليمة، حسّن الصرف، اتبع دورة زراعية، وتجنب زيادة الري."}
    },
    "Healthy Wheat": {
      "en": {"name": "Healthy Wheat", "treatment": "No treatment needed. Maintain proper fertilization and irrigation."},
      "ar": {"name": "قمح سليم", "treatment": "لا يحتاج علاج. حافظ على تسميد وري مناسبين."}
    },
    "Leaf Rust": {
      "en": {"name": "Leaf Rust", "treatment": "Use resistant varieties when possible and apply a suitable fungicide early if infection spreads."},
      "ar": {"name": "صدأ الأوراق", "treatment": "استخدم أصناف مقاومة إن أمكن، ورش مبيد فطري مناسب مبكرًا إذا زادت الإصابة."}
    },
    "Wheat Loose Smut": {
      "en": {"name": "Loose Smut", "treatment": "Treat seeds with fungicide before planting and use certified disease-free seed."},
      "ar": {"name": "التفحم السائب", "treatment": "عالج التقاوي بمبيد فطري قبل الزراعة واستخدم تقاوي معتمدة خالية من المرض."}
    },
  };

  // الحل هنا: التأكد من تصفير المتغير بعد قفله
  Future<void> _loadModel(String modelPath) async {
    if (_interpreter != null) {
      _interpreter!.close();
      _interpreter = null;
    }
    _interpreter = await Interpreter.fromAsset(modelPath);
  }

  Object _preprocessImage(img.Image image, ModelConfig config) {
    img.Image resizedImage = img.copyResize(image, width: config.inputSize, height: config.inputSize);
    int h = config.inputSize;
    int w = config.inputSize;

    if (config.preprocessingType == PreprocessingType.imageNet) {
      var input = List.generate(1, (i) => List.generate(3, (c) => List.generate(h, (y) => List.filled(w, 0.0))));
      for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
          img.Pixel pixel = resizedImage.getPixel(x, y);
          input[0][0][y][x] = ((pixel.r / 255.0) - 0.485) / 0.229;
          input[0][1][y][x] = ((pixel.g / 255.0) - 0.456) / 0.224;
          input[0][2][y][x] = ((pixel.b / 255.0) - 0.406) / 0.225;
        }
      }
      return input;
    } else {
      var input = List.generate(1, (i) => List.generate(h, (y) => List.generate(w, (x) => List.filled(3, 0.0))));
      for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
          img.Pixel pixel = resizedImage.getPixel(x, y);
          if (config.preprocessingType == PreprocessingType.resNet) {
            input[0][y][x][0] = pixel.b.toDouble() - 123.68;
            input[0][y][x][1] = pixel.g.toDouble() - 116.779;
            input[0][y][x][2] = pixel.r.toDouble() - 103.939;
          } else if (config.preprocessingType == PreprocessingType.divide255) {
            input[0][y][x][0] = pixel.r / 255.0;
            input[0][y][x][1] = pixel.g / 255.0;
            input[0][y][x][2] = pixel.b / 255.0;
          }
        }
      }
      return input;
    }
  }

  Future<Map<String, dynamic>> _runInference(img.Image image, ModelConfig config) async {
    await _loadModel(config.modelPath);
    var input = _preprocessImage(image, config);
    var output = List.generate(1, (i) => List.filled(config.classes.length, 0.0));
    _interpreter!.run(input, output);

    List<double> probabilities = output[0];
    int highestIndex = 0;
    double maxProb = probabilities[0];

    for (int i = 1; i < probabilities.length; i++) {
      if (probabilities[i] > maxProb) {
        maxProb = probabilities[i];
        highestIndex = i;
      }
    }
    return {
      "key": config.classes[highestIndex],
      "confidence": maxProb
    };
  }

  Future<Map<String, dynamic>?> analyzePlant(File imageFile) async {
    final bytes = await imageFile.readAsBytes();
    img.Image? originalImage = img.decodeImage(bytes);
    if (originalImage == null) return null;

    var routerResult = await _runInference(originalImage, AppModels.router);
    String plantType = routerResult["key"];

    if (plantType == 'Other') {
      _interpreter?.close();
      _interpreter = null; // تصفير المتغير هنا
      return {"type": "Other"};
    }

    ModelConfig? diseaseConfig;
    Map<String, Map<String, dynamic>> targetInfo = {};

    switch (plantType) {
      case 'Banana':
        diseaseConfig = AppModels.banana;
        targetInfo = bananaInfo;
        break;
      case 'Bean':
        diseaseConfig = AppModels.bean;
        targetInfo = beanInfo;
        break;
      case 'Cucumber':
        diseaseConfig = AppModels.cucumber;
        targetInfo = cucumberInfo;
        break;
      case 'Wheat':
        diseaseConfig = AppModels.wheat;
        targetInfo = wheatInfo;
        break;
    }

    if (diseaseConfig == null) return null;

    var diseaseResult = await _runInference(originalImage, diseaseConfig);
    String diseaseKey = diseaseResult["key"];
    double confidence = diseaseResult["confidence"];

    _interpreter?.close();
    _interpreter = null; // تصفير المتغير هنا

    var info = targetInfo[diseaseKey] ?? {
      "en": {"name": diseaseKey, "treatment": "No information available."},
      "ar": {"name": diseaseKey, "treatment": "لا توجد معلومات متاحة."}
    };

    return {
      "type": plantType,
      "key": diseaseKey,
      "confidence": confidence,
      "en_name": info["en"]["name"],
      "ar_name": info["ar"]["name"],
      "en_treatment": info["en"]["treatment"],
      "ar_treatment": info["ar"]["treatment"],
    };
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null; // تصفير المتغير هنا
  }
}