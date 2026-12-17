"""Transcription vocale par l'API OpenAI (remplace faster-whisper local).

Expose la meme interface que ``faster_whisper.WhisperModel.transcribe`` :
``transcribe(audio, language=..., beam_size=...) -> (segments, info)`` ou chaque
segment a un attribut ``.text``. ``audio`` est un tableau float32 16 kHz ou un
chemin de fichier. La cle vit dans ``transcription.cle`` et ne sert qu'a ca.
"""
from __future__ import annotations

import io
import logging
import wave
from pathlib import Path
from types import SimpleNamespace

import numpy as np

from core.config import reglage

LOG = logging.getLogger("jarvis")
TAUX = 16000


_VOCABULAIRE_DEFAUT = [
    "Jarvis", "Hey Jarvis", "WhatsApp", "Facebook", "Messenger", "Instagram",
    "TikTok", "Snapchat", "YouTube", "Spotify", "Netflix", "Discord", "Chrome",
    "Google", "Gmail", "Outlook", "Zoom", "Teams", "Word", "Excel", "PowerPoint",
    "Bloc-notes", "Explorateur", "Paramètres", "Calculatrice",
]


def _vocabulaire():
    """Indice de vocabulaire pour la transcription : noms propres et noms
    d'applis que le modele ecorche sinon (« WhatsApp », « Facebook »...).
    Combine la liste par defaut, transcription.vocabulaire et les apps config."""
    mots = list(_VOCABULAIRE_DEFAUT)
    mots += [str(m) for m in (reglage("transcription.vocabulaire", []) or [])]
    mots += [str(k) for k in (reglage("apps", {}) or {})]
    vus, uniques = set(), []
    for mot in mots:
        if mot.strip() and mot.lower() not in vus:
            vus.add(mot.lower())
            uniques.append(mot.strip())
    if not uniques:
        return ""
    return ("Conversation en francais avec l'assistant Jarvis. Mots possibles : "
            + ", ".join(uniques) + ".")


class TranscripteurOpenAI:
    def __init__(self):
        cle = str(reglage("transcription.cle", "") or "").strip()
        if not cle:
            raise RuntimeError("cle OpenAI de transcription absente (transcription.cle)")
        from openai import OpenAI
        self.modele = str(reglage("transcription.modele", "gpt-4o-transcribe"))
        self.vocabulaire = _vocabulaire()
        self.client = OpenAI(api_key=cle,
                             timeout=float(reglage("transcription.timeout", 30)),
                             max_retries=1)

    @staticmethod
    def _wav(audio: np.ndarray) -> io.BytesIO:
        pcm = (np.clip(np.asarray(audio, dtype=np.float32), -1.0, 1.0) * 32767).astype(np.int16)
        tampon = io.BytesIO()
        with wave.open(tampon, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(TAUX)
            w.writeframes(pcm.tobytes())
        tampon.seek(0)
        tampon.name = "audio.wav"
        return tampon

    def transcribe(self, audio, language: str = "fr", **_):
        if isinstance(audio, (str, Path)):
            fichier = open(audio, "rb")
        else:
            if len(audio) < TAUX // 10:          # < 0,1 s : l'API refuse, rien a dire
                return [], None
            # Quasi-silence (micro coupe, valeur figee, rien dit) : le modele
            # "hallucine" alors une phrase plausible a partir du vocabulaire fourni
            # (vu : "Salut Jarvis, peux-tu ouvrir Google" sur un enregistrement muet).
            # On n'envoie donc que de l'audio contenant une vraie variation.
            a = np.asarray(audio, dtype=np.float32)
            variation = float(np.abs(a - a.mean()).max())
            if variation < float(reglage("transcription.niveau_min", 0.01)):
                LOG.info("transcription ignoree : audio quasi silencieux (%.4f)", variation)
                return [], None
            fichier = self._wav(audio)
        try:
            options = {"prompt": self.vocabulaire} if self.vocabulaire else {}
            rep = self.client.audio.transcriptions.create(
                model=self.modele, file=fichier, language=language, **options)
        except Exception as e:
            # Une panne d'API (credit epuise, reseau...) ne doit pas tuer Jarvis :
            # on traite comme "rien compris" et on le signale clairement.
            LOG.error("transcription OpenAI: %s", e)
            print(f"  [transcription] erreur API OpenAI : {type(e).__name__} "
                  f"({getattr(e, 'code', '') or e})")
            return [], None
        finally:
            fichier.close()
        texte = (getattr(rep, "text", "") or "").strip()
        return ([SimpleNamespace(text=texte)] if texte else []), None
