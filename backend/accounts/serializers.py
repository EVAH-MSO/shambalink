from django.contrib.auth import get_user_model
from rest_framework import serializers

User = get_user_model()


class UserProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = [
            "id",
            "username",
            "email",
            "role",
            "phone_number",
            "county",
            "is_verified",
        ]
        read_only_fields = ["id", "is_verified"]


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=8)

    class Meta:
        model = User
        fields = [
            "id",
            "username",
            "email",
            "password",
            "role",
            "phone_number",
            "county",
        ]
        read_only_fields = ["id"]

    def validate_role(self, value: str) -> str:
        # Prevent public self-registration as ADMIN; admins are provisioned separately
        if value == User.Role.ADMIN:
            raise serializers.ValidationError(
                "Admin accounts cannot be created through public registration."
            )
        return value

    def create(self, validated_data: dict) -> User:
        password = validated_data.pop("password")
        user = User(**validated_data)
        user.set_password(password)
        user.save()
        return user