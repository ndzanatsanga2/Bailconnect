"""Remplit une base VIDE avec des données de démonstration réalistes.

    python manage.py seed_demo            # ne fait rien si des annonces existent
    python manage.py seed_demo --force    # ajoute quand même (développement)

Comptes publics de démonstration (mot de passe DEMO_PASSWORD, « Bailconnect2026 » par défaut) :
  - locataire.demo@bailconnect.cm  (client)
  - bailleur.demo@bailconnect.cm   (annonceur)
Le compte administrateur reste géré par `ensure_admin` (ADMIN_IDENTIFIER / ADMIN_PASSWORD).
"""
import os
from datetime import timedelta
from pathlib import Path

from django.core.files import File
from django.core.management.base import BaseCommand
from django.db import transaction
from django.utils import timezone

from leads.models import Lead
from listings.models import Amenity, Favorite, Listing, ListingMedia
from messaging.models import Conversation, Message
from reports.models import Report
from users.models import User

MEDIA_DIR = Path(__file__).resolve().parents[2] / "demo_media"
DEMO_PASSWORD_DEFAUT = "Bailconnect2026"
LOCATAIRE_EMAIL = "locataire.demo@bailconnect.cm"
BAILLEUR_EMAIL = "bailleur.demo@bailconnect.cm"

EQUIPEMENTS = ["Climatisation", "Parking", "Eau courante", "Meublé", "Groupe électrogène", "Gardiennage", "Forage", "Cuisine équipée"]

ANNONCES = [
    # (propriétaire, titre, quartier, type, loyer, caution, statut, jours depuis confirmation, photos, équipements, vérifié)
    ("bailleur", "Villa familiale 4 chambres avec jardin", "Bastos", "villa", 650000, 1300000, "publiee", 1,
     ["villa", "duplex", "cuisine", "sdb"], ["Parking", "Gardiennage", "Groupe électrogène", "Forage", "Climatisation"], True),
    ("bailleur", "Appartement 3 pièces lumineux", "Nlongkak", "appartement", 180000, 360000, "publiee", 2,
     ["immeuble", "duplex", "chambre", "cuisine"], ["Eau courante", "Parking", "Cuisine équipée"], True),
    ("bailleur", "Studio meublé proche de l'université", "Ngousso", "studio", 75000, 150000, "publiee", 5,
     ["chambre_simple", "sdb"], ["Meublé", "Eau courante"], False),
    ("bailleur", "Chambre moderne dans résidence calme", "Essos", "chambre", 35000, 70000, "en_attente", None,
     ["chambre", "sdb"], ["Eau courante"], False),
    ("bailleur", "Appartement 2 chambres avec balcon", "Biyem-Assi", "appartement", 120000, 240000, "expiree", 12,
     ["immeuble", "cuisine", "chambre"], ["Eau courante", "Parking"], False),
    ("agent", "Duplex standing avec terrasse", "Bastos", "appartement", 450000, 900000, "publiee", 0,
     ["duplex", "cuisine", "sdb", "chambre"], ["Climatisation", "Groupe électrogène", "Gardiennage", "Cuisine équipée", "Parking"], True),
    ("agent", "Studio neuf avec douche interne", "Mendong", "studio", 60000, 120000, "publiee", 3,
     ["chambre_simple", "sdb", "cuisine"], ["Eau courante", "Forage"], True),
    ("agent", "Grande chambre meublée", "Mvog-Mbi", "chambre", 40000, 80000, "publiee", 4,
     ["chambre", "sdb"], ["Meublé", "Eau courante"], False),
    ("agent", "Villa 3 chambres dans quartier résidentiel", "Odza", "villa", 300000, 600000, "publiee", 6,
     ["villa", "duplex", "chambre"], ["Parking", "Forage", "Gardiennage"], False),
    ("agent", "Appartement 2 pièces près du marché", "Nsam", "appartement", 95000, 190000, "louee", 9,
     ["immeuble", "chambre", "cuisine"], ["Eau courante"], False),
]

DESCRIPTION = (
    "{type} à {quartier}, Yaoundé. Logement propre et sécurisé, accès facile en taxi. "
    "Visites possibles du lundi au samedi sur rendez-vous via la messagerie Bailconnect."
)


class Command(BaseCommand):
    help = "Crée des comptes, annonces, favoris et conversations de démonstration."

    def add_arguments(self, parser):
        parser.add_argument("--force", action="store_true", help="Ajouter même si des annonces existent déjà.")

    @transaction.atomic
    def handle(self, *args, **options):
        if Listing.objects.exists() and not options["force"]:
            self.stdout.write("Des annonces existent déjà : données de démonstration non ajoutées.")
            return
        mot_de_passe = os.environ.get("DEMO_PASSWORD", DEMO_PASSWORD_DEFAUT)
        now = timezone.now()

        locataire = self._user(LOCATAIRE_EMAIL, "Aïcha Mbarga", "locataire", mot_de_passe, phone="+237690000101", city="Bastos")
        bailleur = self._user(BAILLEUR_EMAIL, "Jean-Paul Ondoa", "annonceur", mot_de_passe, phone="+237690000102",
                              whatsapp="+237690000102", annonceur_type="bailleur")
        agent = self._user("agence.etoile@bailconnect.cm", "Agence Étoile Immobilier", "annonceur", None, phone="+237690000103",
                           whatsapp="+237690000103", annonceur_type="agent")
        autre = self._user("brice.nkolo@bailconnect.cm", "Brice Nkolo", "locataire", None, phone="+237690000104", city="Essos")

        equipements = {nom: Amenity.objects.get_or_create(name=nom)[0] for nom in EQUIPEMENTS}
        proprietaires = {"bailleur": bailleur, "agent": agent}
        annonces = []
        for proprio, titre, quartier, type_bien, loyer, caution, statut, jours, photos, equip, verifie in ANNONCES:
            owner = proprietaires[proprio]
            confirme = now - timedelta(days=jours) if jours is not None else None
            listing = Listing.objects.create(
                owner=owner, title=titre, neighborhood=quartier, property_type=type_bien,
                description=DESCRIPTION.format(type=dict(Listing.PropertyType.choices)[type_bien], quartier=quartier),
                rent_amount=loyer, deposit_amount=caution,
                terms="Caution de 2 mois, avance de 3 mois de loyer. Contrat de bail écrit.",
                whatsapp_number=owner.whatsapp_number, status=statut, verified=verifie,
                last_confirmed_at=confirme,
            )
            listing.amenities.set([equipements[e] for e in equip])
            for ordre, nom in enumerate(photos):
                with open(MEDIA_DIR / f"{nom}.jpg", "rb") as f:
                    ListingMedia.objects.create(listing=listing, media_type="photo", order=ordre,
                                                file=File(f, name=f"demo_{nom}.jpg"))
            annonces.append(listing)

        publiees = [a for a in annonces if a.status == "publiee"]
        for a in publiees[:3]:
            Favorite.objects.get_or_create(user=locataire, listing=a)
        for a, client in [(annonces[0], locataire), (annonces[1], locataire), (annonces[1], autre), (annonces[2], autre)]:
            Lead.objects.get_or_create(listing=a, tenant=client)

        conv = Conversation.objects.create(listing=annonces[0], client=locataire, annonceur=bailleur)
        for auteur, texte in [
            (locataire, "Bonjour, la villa de Bastos est-elle toujours disponible ?"),
            (bailleur, "Bonjour Aïcha, oui elle est disponible. Souhaitez-vous la visiter ?"),
            (locataire, "Oui, samedi matin vers 10 h si possible."),
            (bailleur, "Parfait, rendez-vous samedi à 10 h devant le portail."),
        ]:
            Message.objects.create(conversation=conv, author=auteur, text=texte, is_read=True)
        conv2 = Conversation.objects.create(listing=annonces[1], client=autre, annonceur=bailleur)
        Message.objects.create(conversation=conv2, author=autre, text="Bonsoir, le loyer est-il négociable ?")

        Report.objects.create(listing=annonces[8], reporter=autre, reason="deja_loue",
                              description="Le gardien m'a dit que la villa était déjà occupée.")

        self.stdout.write(self.style.SUCCESS(
            f"Démonstration créée : {len(annonces)} annonces. Comptes : {LOCATAIRE_EMAIL} et {BAILLEUR_EMAIL}."))

    def _user(self, email, nom, role, mot_de_passe, phone=None, city="", whatsapp="", annonceur_type=""):
        user = User.objects.filter(email=email).first()
        if user:
            return user
        return User.objects.create_user(
            email=email, phone_number=phone, role=role, password=mot_de_passe, full_name=nom,
            city=city, whatsapp_number=whatsapp, annonceur_type=annonceur_type,
        )
