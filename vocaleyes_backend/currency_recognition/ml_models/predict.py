import os
import numpy as np
from tensorflow.keras.models import load_model
from tensorflow.keras.preprocessing import image
from PIL import Image  # ✅ هنا

# Path للنموذج
MODEL_PATH = os.path.join(os.path.dirname(__file__), "model_monnaie_algerienne.keras")

# تحميل النموذج مرة وحدة
model = load_model(MODEL_PATH)

# قائمة الفئات حسب dataset ديالك
classes = ['50DA', '100DA', '200DA', '500DA', '1000DA']

def predict_image(img_path):
    """Predict currency class from image path"""
    
    # ✅ هاد الجزء هو resize وتحويل الصورة قبل prediction
    img = Image.open(img_path)
    img = img.resize((64, 64))  # نفس الحجم اللي درتيه في التدريب
    img_array = np.array(img) / 255.0
    img_array = np.expand_dims(img_array, axis=0)

    # prediction
    pred = model.predict(img_array)
    class_index = np.argmax(pred)
    return classes[class_index]
