
from proteus import Model, config

# Adresse du serveur GNU Health
GNUHEALTH_URL = "http://localhost:8002/gnuhealth/"


def search_patients(search_term: str, username: str, password: str):
    """
    Recherche des patients dans GNU Health.

    Retourne les patients dont le prénom correspond
    au terme recherché.
    """

    parts = search_term.split()
    if len(parts) == 2:
        first = parts[0]
        second = parts[1]
        print("Prénom recherché :", first)
        print("Nom recherché :", second)
    else:
        print("Recherche par un seul terme :", parts[0])

    with config.set_xmlrpc_session(
        GNUHEALTH_URL,
        username,
        password
    ):
        Patient = Model.get("gnuhealth.patient")
        # Si la recherche contient uniquement des chiffres,
        # on vérifie s'il s'agit d'un identifiant GNU Health.
        if search_term.isdigit():

            patients = Patient.find([
                ("id", "=", int(search_term))
            ], limit=20)

            results = []

            for patient in patients:
                party = patient.party

                results.append({
                    "gnuhealth_patient_id": patient.id,
                    "party_id": party.id,
                    "first_name": party.name,
                    "last_name": party.lastname,
                })

            return results
        Party = Model.get("party.party")
        # Recherche selon le nombre de mots saisis
        if len(parts) == 2:
            first = parts[0]
            second = parts[1]

            # Recherche Prénom + Nom
            parties = Party.find([
                ("is_patient", "=", True),
                ("name", "ilike", f"%{first}%"),
                ("lastname", "ilike", f"%{second}%")
            ], limit=20)

            # Recherche Nom + Prénom (ordre inversé)
            parties_reverse = Party.find([
                ("is_patient", "=", True),
                ("name", "ilike", f"%{second}%"),
                ("lastname", "ilike", f"%{first}%")
            ], limit=20)

            all_parties = parties + parties_reverse

        else:
            # Recherche avec un seul terme
            first_name_parties = Party.find([
                ("is_patient", "=", True),
                ("name", "ilike", f"%{search_term}%")
            ], limit=20)

            last_name_parties = Party.find([
                ("is_patient", "=", True),
                ("lastname", "ilike", f"%{search_term}%")
            ], limit=20)

            all_parties = first_name_parties + last_name_parties

        # Suppression des doublons
        unique_parties = {
            party.id: party
            for party in all_parties
        }

        # Récupération des dossiers patients
        results = []

        for party in unique_parties.values():
            patients = Patient.find([
                ("party", "=", party.id)
            ], limit=1)

            for patient in patients:
                results.append({
                    "gnuhealth_patient_id": patient.id,
                    "party_id": party.id,
                    "first_name": party.name,
                    "last_name": party.lastname,
                })

        return results