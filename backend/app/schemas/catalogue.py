from decimal import Decimal
from pydantic import BaseModel, ConfigDict, Field
class CategoryOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: int
    name: str
    display_order: int
class BookOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    title: str
    author: str
    summary: str
    cover_ref: str
    price: Decimal
    access_type: str
    featured: bool
    category_id: int
