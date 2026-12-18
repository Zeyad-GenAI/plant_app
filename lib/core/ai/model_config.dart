enum PreprocessingType {
  imageNet,   // PyTorch (Banana, Wheat, Router)
  resNet,     // Keras ResNet50 (Bean)
  divide255   // Keras VGG16 (Cucumber)
}

class ModelConfig {
  final String modelPath;
  final int inputSize;
  final List<String> classes;
  final PreprocessingType preprocessingType;

  ModelConfig({
    required this.modelPath,
    required this.inputSize,
    required this.classes,
    required this.preprocessingType,
  });
}

class AppModels {
  static final router = ModelConfig(
    modelPath: 'assets/models/router_model.tflite',
    inputSize: 224,
    classes: ['Banana', 'Bean', 'Cucumber', 'Other', 'Wheat'],
    preprocessingType: PreprocessingType.imageNet,
  );

  static final banana = ModelConfig(
    modelPath: 'assets/models/banana_model.tflite',
    inputSize: 224,
    classes: ['cordana', 'sigatoka', 'pestalotiopsis', 'healthy'],
    preprocessingType: PreprocessingType.imageNet,
  );

  static final bean = ModelConfig(
    modelPath: 'assets/models/bean_model.tflite',
    inputSize: 224,
    classes: ['angular_leaf_spot', 'bean_rust', 'healthy'],
    preprocessingType: PreprocessingType.resNet,
  );

  static final cucumber = ModelConfig(
    modelPath: 'assets/models/cucumber_model.tflite',
    inputSize: 224,
    classes: ['Downy Mildew', 'Healthy Leaf', 'Powdery Mildew'],
    preprocessingType: PreprocessingType.divide255,
  );

  static final wheat = ModelConfig(
    modelPath: 'assets/models/wheat_model.tflite',
    inputSize: 128,
    classes: ['Crown and Root Rot', 'Healthy Wheat', 'Leaf Rust', 'Wheat Loose Smut'],
    preprocessingType: PreprocessingType.imageNet,
  );
}