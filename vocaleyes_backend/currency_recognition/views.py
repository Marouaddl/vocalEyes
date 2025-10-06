from django.http import HttpResponse
from django.views.decorators.csrf import csrf_exempt
from django.core.files.storage import default_storage
from gtts import gTTS
import io
import os
import time
import logging

from .ml_models.predict import predict_image  # استدعاء prediction

logger = logging.getLogger(__name__)

@csrf_exempt
def recognize_algerian_currency(request):
    """API qui identifie la devise via CNN et génère audio"""
    if request.method == "POST" and request.FILES.get("frame"):
        temp_file_path = None
        try:
            # Sauvegarder l'image temporairement
            image_file = request.FILES["frame"]
            file_name = f"currency_{int(time.time())}.jpg"
            temp_file_path = default_storage.save(file_name, image_file)
            full_file_path = default_storage.path(temp_file_path)

            # Prediction via CNN
            currency_class = predict_image(full_file_path)

            response_text = f"هذه عملة جزائرية من نوع {currency_class}"

            # Convertir en audio
            tts = gTTS(text=response_text, lang='ar', slow=False)
            audio_buffer = io.BytesIO()
            tts.write_to_fp(audio_buffer)
            audio_buffer.seek(0)

            response = HttpResponse(audio_buffer.getvalue(), content_type="audio/mpeg")
            response['Content-Disposition'] = 'inline; filename="currency_recognition.mp3"'
            response['Access-Control-Allow-Origin'] = '*'

            logger.info(f"Prediction audio: {response_text}")
            return response

        except Exception as e:
            logger.error(f"Erreur: {e}")
            tts = gTTS(text="حدث خطأ في التعرف على العملة. يرجى المحاولة مرة أخرى", lang='ar')
            audio_buffer = io.BytesIO()
            tts.write_to_fp(audio_buffer)
            return HttpResponse(audio_buffer.getvalue(), content_type="audio/mpeg")

        finally:
            # Nettoyage
            try:
                if temp_file_path and default_storage.exists(temp_file_path):
                    default_storage.delete(temp_file_path)
            except:
                pass

    # Si pas d'image
    tts = gTTS(text="لم يتم إرسال صورة. يرجى التقاط صورة للعملة", lang='ar')
    audio_buffer = io.BytesIO()
    tts.write_to_fp(audio_buffer)
    return HttpResponse(audio_buffer.getvalue(), content_type="audio/mpeg")
