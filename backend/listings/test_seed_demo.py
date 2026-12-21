import pytest
from django.core.management import call_command

from listings.models import Listing, ListingMedia
from messaging.models import Conversation
from users.models import User


@pytest.mark.django_db
def test_seed_demo_remplit_une_base_vide_et_reste_idempotent(settings, tmp_path):
    settings.MEDIA_ROOT = tmp_path
    call_command("seed_demo", verbosity=0)
    assert Listing.objects.count() == 10
    assert Listing.objects.filter(status="publiee").count() == 7
    assert ListingMedia.objects.filter(media_type="photo").count() >= 10
    assert Conversation.objects.count() == 2
    locataire = User.objects.get(email="locataire.demo@bailconnect.cm")
    assert locataire.check_password("Bailconnect2026")
    assert User.objects.get(email="agence.etoile@bailconnect.cm").has_usable_password() is False

    call_command("seed_demo", verbosity=0)  # base non vide : rien n'est ajouté
    assert Listing.objects.count() == 10
