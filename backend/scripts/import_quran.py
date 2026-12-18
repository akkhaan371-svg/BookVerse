import argparse
import hashlib
from pathlib import Path
from collections import defaultdict

COUNTS = [7,286,200,176,120,165,206,75,129,109,123,111,43,52,99,128,111,110,98,135,112,78,118,64,77,227,93,88,69,60,34,30,73,54,45,83,182,88,75,85,54,53,89,59,37,35,38,29,18,45,60,49,62,55,78,96,29,22,24,13,14,11,11,18,12,12,30,52,52,44,28,28,20,56,40,31,50,40,46,42,29,19,36,25,22,17,19,26,30,20,15,21,11,8,8,19,5,8,8,11,11,8,3,9,5,4,7,3,6,3,5,4,5,6]
NAMES = 'Al-Fatihah|Al-Baqarah|Ali Imran|An-Nisa|Al-Maidah|Al-Anam|Al-Araf|Al-Anfal|At-Tawbah|Yunus|Hud|Yusuf|Ar-Rad|Ibrahim|Al-Hijr|An-Nahl|Al-Isra|Al-Kahf|Maryam|Ta-Ha|Al-Anbiya|Al-Hajj|Al-Muminun|An-Nur|Al-Furqan|Ash-Shuara|An-Naml|Al-Qasas|Al-Ankabut|Ar-Rum|Luqman|As-Sajdah|Al-Ahzab|Saba|Fatir|Ya-Sin|As-Saffat|Sad|Az-Zumar|Ghafir|Fussilat|Ash-Shura|Az-Zukhruf|Ad-Dukhan|Al-Jathiyah|Al-Ahqaf|Muhammad|Al-Fath|Al-Hujurat|Qaf|Adh-Dhariyat|At-Tur|An-Najm|Al-Qamar|Ar-Rahman|Al-Waqiah|Al-Hadid|Al-Mujadilah|Al-Hashr|Al-Mumtahanah|As-Saff|Al-Jumuah|Al-Munafiqun|At-Taghabun|At-Talaq|At-Tahrim|Al-Mulk|Al-Qalam|Al-Haqqah|Al-Maarij|Nuh|Al-Jinn|Al-Muzzammil|Al-Muddaththir|Al-Qiyamah|Al-Insan|Al-Mursalat|An-Naba|An-Naziat|Abasa|At-Takwir|Al-Infitar|Al-Mutaffifin|Al-Inshiqaq|Al-Buruj|At-Tariq|Al-Ala|Al-Ghashiyah|Al-Fajr|Al-Balad|Ash-Shams|Al-Layl|Ad-Duha|Ash-Sharh|At-Tin|Al-Alaq|Al-Qadr|Al-Bayyinah|Az-Zalzalah|Al-Adiyat|Al-Qariah|At-Takathur|Al-Asr|Al-Humazah|Al-Fil|Quraysh|Al-Maun|Al-Kawthar|Al-Kafirun|An-Nasr|Al-Masad|Al-Ikhlas|Al-Falaq|An-Nas'.split('|')
EXPECTED_HASH = '6933e133dd56db778c801bf738848454e43648105a151e8d84d86a7cae39ec5f'

def load(path):
    raw = path.read_bytes()
    if hashlib.sha256(raw).hexdigest() != EXPECTED_HASH:
        raise ValueError('File differs from the uploaded original. Use the exact original file.')
    groups = defaultdict(list)
    notice = []
    pairs = []
    for line in raw.decode('utf-8-sig').splitlines():
        if line.startswith('#'):
            notice.append(line)
        elif line.strip():
            s,a,verse = line.split('|',2)
            s,a = int(s),int(a)
            if not verse or notice:
                raise ValueError('Invalid verse or ordering')
            pairs.append((s,a))
            groups[s].append(verse)
    expected = [(s,a) for s,n in enumerate(COUNTS,1) for a in range(1,n+1)]
    if pairs != expected or len(NAMES)!=114 or len(pairs)!=6236:
        raise ValueError('Verse sequence validation failed')
    return groups, '\n'.join(notice)

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--dry-run',action='store_true')
    p.add_argument('--file',type=Path,default=Path(__file__).with_name('quran-uthmani.txt'))
    args=p.parse_args()
    groups,notice=load(args.file)
    print('VALIDATED: 114 Surahs, 6236 Ayahs; exact uploaded file hash matched')
    from app.database import SessionLocal
    from app.models import Book, BookEdition, BookChapter
    with SessionLocal() as db:
        book=db.get(Book,'BV054')
        if book is None or 'quran' not in book.title.lower() or not book.is_active:
            raise ValueError('Expected active Quran catalogue entry BV054 not found')
        if db.query(BookEdition).filter_by(book_id='BV054').first():
            raise ValueError('Existing Quran edition found; stopping without replacing anything')
        print('Catalogue:',book.id,book.title,'access:',book.access_type)
        if args.dry_run:
            print('DRY RUN: no database changes')
            return
        edition=BookEdition(book_id=book.id,edition_name='Tanzil Uthmani v1.1',language='ar',content_format='chapters',rights_status='open_license',rights_basis='CC BY 3.0; verbatim only; attribution and copyright notice required',rights_territory='Worldwide subject to source terms',source_url='https://tanzil.net/',source_attribution=notice,is_readable=True,is_active=True)
        db.add(edition)
        db.flush()
        for s,verses in groups.items():
            body='\n\n'.join(verses)
            db.add(BookChapter(edition_id=edition.id,chapter_number=s,title=f'{s}. {NAMES[s-1]}',body_text=body,word_count=len(body.split()),source_anchor=f'tanzil:uthmani:{s}'))
        db.flush()
        rows=db.query(BookChapter).filter_by(edition_id=edition.id).order_by(BookChapter.chapter_number).all()
        if len(rows)!=114 or any(r.body_text!='\n\n'.join(groups[r.chapter_number]) for r in rows):
            raise ValueError('Database text verification failed')
        db.commit()
        print('IMPORTED BV054: 114 Surahs, 6236 Ayahs')

if __name__=='__main__':
    main()
