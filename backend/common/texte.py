import unicodedata


def normaliser(texte):
    """Retire les accents et met en minuscule, pour une recherche
    insensible aux accents : un client qui tape "demenagement" doit
    retrouver le service "Déménagement", sans avoir à taper l'accent."""

    if not texte:
        return ''
    sans_accents = unicodedata.normalize('NFKD', texte)
    return ''.join(c for c in sans_accents if not unicodedata.combining(c)).lower()
