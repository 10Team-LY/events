from dataclasses import dataclass
from datetime import datetime
from typing import Mapping, Optional, Protocol


@dataclass(frozen=True)
class EventRenderContext:
    """Pure, ORM-free representation of event metadata needed for card rendering."""

    event_id: int
    title: str
    date: datetime
    ends_at: Optional[datetime] = None
    venue_name: str = ''
    venue_address: str = ''
    city: str = ''
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    place_id: str = ''
    access_mode: str = 'personal_invites'
    lang: str = 'ar'


class CardRenderer(Protocol):
    """Port for server-side invitation card image synthesis."""

    def render_card(
        self,
        template_id: str,
        palette_id: str,
        fields: Mapping[str, str],
        event: EventRenderContext,
        *,
        qr_payload: str,
        guest_name: Optional[str] = None,
        scale: float = 1.0,
    ) -> bytes:
        """Renders a card PNG byte buffer for the supplied template, palette, and payload."""
        ...
