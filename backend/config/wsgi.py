"""
WSGI config for config project.

It exposes the WSGI callable as a module-level variable named ``application``.

For more information on this file, see
https://docs.djangoproject.com/en/5.2/howto/deployment/wsgi/
"""

import os

from django.core.wsgi import get_wsgi_application

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')

application = get_wsgi_application()


def _preparer_base_sur_vercel():
    """Sur Vercel (pas de commande de démarrage), applique les migrations,
    crée l'admin (ADMIN_IDENTIFIER/ADMIN_PASSWORD) et, si DEMO_SEED=true,
    les données de démonstration — une seule instance à la fois grâce à un
    verrou PostgreSQL."""
    import logging

    from django.conf import settings
    from django.core.management import call_command
    from django.db import connection

    if not getattr(settings, "SUR_VERCEL", False) or os.environ.get("AUTO_SETUP", "true").lower() != "true":
        return
    try:
        postgres = connection.vendor == "postgresql"
        if postgres:
            with connection.cursor() as cursor:
                cursor.execute("SELECT pg_advisory_lock(41071)")
        try:
            call_command("migrate", interactive=False, verbosity=0)
            call_command("ensure_admin", verbosity=0)
            if os.environ.get("DEMO_SEED", "").lower() == "true":
                call_command("seed_demo", verbosity=0)
        finally:
            if postgres:
                with connection.cursor() as cursor:
                    cursor.execute("SELECT pg_advisory_unlock(41071)")
    except Exception:
        logging.getLogger(__name__).exception("Préparation automatique de la base impossible")


_preparer_base_sur_vercel()

