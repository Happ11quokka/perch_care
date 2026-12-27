from app.models.base import Base
from app.models.user import User
from app.models.pet import Pet
from app.models.weight_record import WeightRecord
from app.models.weight_measurement import WeightMeasurement
from app.models.daily_record import DailyRecord
from app.models.food_record import FoodRecord
from app.models.food_meal import FoodMeal
from app.models.registered_food import RegisteredFood
from app.models.food_label_reading import FoodLabelReading
from app.models.water_record import WaterRecord
from app.models.ai_health_check import AiHealthCheck
from app.models.schedule import Schedule
from app.models.notification import Notification
from app.models.social_account import SocialAccount
from app.models.ai_encyclopedia_log import AiEncyclopediaLog
from app.models.device_token import DeviceToken
from app.models.ai_vision_log import AiVisionLog
from app.models.ai_chat_session import AiChatSession, AiChatSessionBird
from app.models.ai_chat_message import AiChatMessage
from app.models.pet_insight import PetInsight
from app.models.breed_standard import BreedStandard
from app.models.password_reset_code import PasswordResetCode
from app.models.signup_code import SignupCode
from app.models.unlinked_login import UnlinkedLogin
from app.models.demo_usage_log import DemoUsageLog
from app.models.feature_switch import FeatureSwitch, FeatureTester
from app.models.hospital import HolidayOverride, Hospital, HospitalChange, HospitalReport
from app.models.notification_settings import NotificationSettings
from app.models.push_outbox import PushOutbox
from app.models.shelter import Shelter, ShelterBird, ShelterReading
from app.models.terms_agreement import TermsAgreement
from app.models.first_use_step import FirstUseStep
from app.models.friend import FriendBlock, FriendCode, FriendNudge, FriendRequest, Friendship
from app.models.pending_answer import PendingAnswer
from app.models.deleted_record import DeletedRecord
from app.models.kept_streak_day import KeptStreakDay
from app.models.bird_care import BirdCare
from app.models.answer_report import AnswerReport

# KnowledgeChunk uses separate VectorBase — NOT registered in main Base.metadata
# Import it directly where needed: from app.models.knowledge_chunk import KnowledgeChunk

__all__ = ["Base", "User", "Pet", "WeightRecord", "WeightMeasurement", "DailyRecord", "FoodRecord", "FoodMeal", "RegisteredFood", "FoodLabelReading", "WaterRecord", "AiHealthCheck", "Schedule", "Notification", "SocialAccount", "AiEncyclopediaLog", "DeviceToken", "AiVisionLog", "AiChatSession", "AiChatSessionBird", "AiChatMessage", "PetInsight", "BreedStandard", "PasswordResetCode", "SignupCode", "UnlinkedLogin", "DemoUsageLog", "FeatureSwitch", "FeatureTester", "Hospital", "HospitalChange", "HospitalReport", "HolidayOverride", "NotificationSettings", "PushOutbox", "Shelter", "ShelterBird", "ShelterReading", "TermsAgreement", "FirstUseStep", "DeletedRecord", "KeptStreakDay", "BirdCare", "PendingAnswer", "FriendBlock", "FriendCode", "FriendNudge", "FriendRequest", "Friendship", "AnswerReport"]
