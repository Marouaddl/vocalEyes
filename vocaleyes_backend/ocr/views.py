import pytesseract
from PIL import Image
from gtts import gTTS
from django.http import HttpResponse, JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.core.files.storage import default_storage
import io
import os
import time
import re
import logging

# Configure logging
logger = logging.getLogger(__name__)

# Set Tesseract path
try:
    possible_paths = [
        r"C:\Program Files\Tesseract-OCR\tesseract.exe",
        r"C:\Program Files (x86)\Tesseract-OCR\tesseract.exe",
        "/usr/bin/tesseract",
        "/usr/local/bin/tesseract",
    ]
    for path in possible_paths:
        if os.path.exists(path):
            pytesseract.pytesseract.tesseract_cmd = path
            logger.info(f"✅ Tesseract found at: {path}")
            break
    else:
        logger.error("❌ Tesseract not found - Please install it")
        raise Exception("Tesseract not found")
except Exception as e:
    logger.error(f"❌ Tesseract error: {e}")
    raise

def clean_english_text(text):
    """Clean extracted text."""
    if not text:
        return ""
    text = re.sub(r'[^\w\s.,!?;:]', ' ', text)
    text = re.sub(r'\s+', ' ', text)
    return text.strip()

@csrf_exempt
def process_frame(request):
    if request.method != "POST" or not request.FILES.get("frame"):
        logger.warning("⚠️ No image received")
        return JsonResponse({"error": "No image received"}, status=400)

    temp_file_path = None
    try:
        logger.info("📥 Request received")

        # Validate file size
        image_file = request.FILES["frame"]
        if image_file.size == 0:
            return JsonResponse({"error": "Empty image file"}, status=400)

        # Save image temporarily
        file_name = f"temp_{int(time.time())}.jpg"
        temp_file_path = default_storage.save(file_name, image_file)
        full_file_path = default_storage.path(temp_file_path)
        logger.info(f"📸 Image saved: {full_file_path}")

        # Image preprocessing
        img = Image.open(full_file_path)
        logger.info(f"🖼️ Image format: {img.format}")

        # Resize and preprocess image for faster OCR
        img = img.resize((800, 600), Image.Resampling.LANCZOS)  # Resize to smaller dimensions
        img = img.convert('L')  # Convert to grayscale

        # Perform OCR
        try:
            text = pytesseract.image_to_string(img, lang="eng", config='--psm 6')
            logger.info(f"📝 Extracted text: '{text}'")
        except Exception as ocr_error:
            logger.error(f"❌ OCR error: {ocr_error}")
            return JsonResponse({"error": f"OCR Error: {str(ocr_error)}"}, status=500)

        # Clean text
        cleaned_text = clean_english_text(text)
        logger.info(f"🧹 Cleaned text: '{cleaned_text}'")

        if not cleaned_text:
            logger.warning("⚠️ No text detected")
            return JsonResponse({"error": "No text found"}, status=400)

        # Convert text to speech with normal speed
        try:
            logger.info("🔊 Converting to speech...")
            tts = gTTS(text=cleaned_text, lang='en', slow=True)  # Set slow=True for normal speed
            audio_buffer = io.BytesIO()
            tts.write_to_fp(audio_buffer)
            audio_buffer.seek(0)
            audio_data = audio_buffer.getvalue()

            if len(audio_data) == 0:
                raise Exception("Empty audio file generated")
            logger.info(f"🎵 Audio generated: {len(audio_data)} bytes")
        except Exception as tts_error:
            logger.error(f"❌ TTS error: {tts_error}")
            return JsonResponse({"error": f"TTS Error: {str(tts_error)}"}, status=500)

        # Prepare response
        response = HttpResponse(audio_data, content_type="audio/mpeg")
        response['Content-Disposition'] = 'attachment; filename="speech.mp3"'
        response['Access-Control-Allow-Origin'] = '*'
        logger.info("✅ Request processed successfully")
        return response

    except Exception as e:
        logger.error(f"💥 General error: {e}")
        return JsonResponse({"error": f"Server Error: {str(e)}"}, status=500)

    finally:
        # Cleanup
        try:
            if temp_file_path and default_storage.exists(temp_file_path):
                default_storage.delete(temp_file_path)
                logger.info("🧹 Temporary file cleaned")
        except Exception as clean_error:
            logger.error(f"❌ Cleanup error: {clean_error}")