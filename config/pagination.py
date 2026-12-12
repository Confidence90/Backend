"""BaaraLink – Pagination par défaut de l'API."""
from rest_framework.pagination import PageNumberPagination


class StandardPagination(PageNumberPagination):
    """Pagination par numéro de page, avec taille réglable par le client.

    ?page=2&page_size=6 — page_size est plafonné à max_page_size.
    """
    page_size = 20
    page_size_query_param = 'page_size'
    max_page_size = 100
