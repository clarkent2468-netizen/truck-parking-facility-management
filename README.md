# Truck Parking Facility Management

Blockchain solution designed to streamline truck parking operations with transparent space allocation and reservation management.

**Key Features:**
- Facility operators register their locations and define total capacity
- Individual parking spaces configured with rates, security features, and amenity lists
- Real-time availability tracking as spaces move between vacant and occupied states
- Reservation system calculates costs based on daily rates and stay duration
- Operators and tenants can end reservations with automatic space release
- Rate updates restricted to vacant spaces only

The contract maintains three primary data structures: operator profiles tracking facility-wide metrics, detailed space records with occupancy status, and active reservations linking tenants to their spaces. Authorization checks ensure operators control their facilities while both operators and tenants can manage active reservations.
