from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static

urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/currency/', include('currency_recognition.urls')),  # Reconnaissance devise
    path('api/ocr/', include('ocr.urls')),  # ← AJOUTEZ CETTE LIGNE pour la reconnaissance texte
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)