
from getpass import getpass
from backend.app.gnuhealth import search_patients

USERNAME = "admin"

password = getpass("Mot de passe GNU Health : ")
search_term = input("Prénom du patient à rechercher : ")

try:
    patients = search_patients(
        search_term,
        USERNAME,
        password
    )

    print("\nRésultats :")

    for patient in patients:
        print(patient)

    if not patients:
        print("Aucun patient trouvé.")

except Exception as error:
    print(f"Erreur : {type(error).__name__}: {error}")
