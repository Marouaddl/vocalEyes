from django.urls import path
from . import views

urlpatterns = [
    path('recognize-algerian-currency/', views.recognize_algerian_currency, name='recognize_algerian_currency'),
]