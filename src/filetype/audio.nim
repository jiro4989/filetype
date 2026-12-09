import types
import private/util

const
  typeMidi* = newFileType("audio/midi", "mid")
  typeMp3* = newFileType("audio/mpeg", "mp3")
  typeM4a* = newFileType("audio/mp4", "m4a")
  typeOgg* = newFileType("audio/ogg", "ogg")
  typeFlac* = newFileType("audio/x-flac", "flac")
  typeWav* = newFileType("audio/x-wav", "wav")
  typeAmr* = newFileType("audio/amr", "amr")
  typeAac* = newFileType("audio/aac", "aac")
  typeAiff* = newFileType("audio/x-aiff", "aiff")
  typeOpus* = newFileType("audio/opus", "opus")
  typeDff* = newFileType("audio/x-dff", "dff")
  typeApe* = newFileType("audio/ape", "ape")
  typeVoc* = newFileType("audio/x-voc", "voc")
  typeAu* = newFileType("audio/basic", "au")
  typeWv* = newFileType("audio/x-wavpack", "wv")
  typeAc3* = newFileType("audio/ac3", "ac3")

  magicNumberMidi = @[0x4d'u8, 0x54, 0x68, 0x64]
  magicNumberOgg = @[0x4f'u8, 0x67, 0x67, 0x53]
  magicNumberFlac = @[0x66'u8, 0x4c, 0x61, 0x43]
  magicNumberAmr = @[0x23'u8, 0x21, 0x41, 0x4d, 0x52, 0x0a]
  magicNumberApe = str2Bytes("MAC ")
  magicNumberVoc = str2Bytes("Creative Voice File\x1a")
  magicNumberAu = str2Bytes(".snd")
  magicNumberWv = str2Bytes("wvpk")
  magicNumberAc3 = @[0x0b'u8, 0x77]

func isMp3*(buf: openArray[byte]): bool =
  checkMagicNumber(buf, @[0x49'u8, 0x44, 0x33]) or checkMagicNumber(buf, @[
      0xff'u8, 0xfb])
generateFileFunc Mp3

func isAac*(buf: openArray[byte]): bool =
  checkMagicNumber(buf, @[0xff'u8, 0xf1]) or checkMagicNumber(buf, @[0xff'u8, 0xf9])
generateFileFunc Aac

func isM4a*(buf: openArray[byte]): bool =
  if 10 < buf.len and
      buf[4] == 'f'.byte and buf[5] == 't'.byte and
      buf[6] == 'y'.byte and buf[7] == 'p'.byte and
      buf[8] == 'M'.byte and buf[9] == '4'.byte and
      buf[10] == 'A'.byte:
    return true
  if 3 < buf.len:
    return buf[0] == 'M'.byte and buf[1] == '4'.byte and
      buf[2] == 'A'.byte and buf[3] == ' '.byte
  return false
generateFileFunc M4a

func isAiff*(buf: openArray[byte]): bool =
  return 11 < buf.len and
    buf[0] == 'F'.byte and buf[1] == 'O'.byte and
    buf[2] == 'R'.byte and buf[3] == 'M'.byte and
    buf[8] == 'A'.byte and buf[9] == 'I'.byte and
    buf[10] == 'F'.byte and buf[11] == 'F'.byte
generateFileFunc Aiff

func isWav*(buf: openArray[byte]): bool =
  #magicNumberWav = @[0x52'u8, 0x49, 0x46, 0x46, 0x57, 0x41, 0x56, 0x45]
  if 11 < buf.len:
    return buf[0] == 0x52'u8 and
           buf[1] == 0x49'u8 and
           buf[2] == 0x46'u8 and
           buf[3] == 0x46'u8 and
           buf[8] == 0x57'u8 and
           buf[9] == 0x41'u8 and
           buf[10] == 0x56'u8 and
           buf[11] == 0x45'u8
generateFileFunc Wav

generateFunc Midi
generateFunc Ogg
generateFunc Flac
generateFunc Amr
generateFunc Ape
generateFunc Voc
generateFunc Au
generateFunc Wv
generateFunc Ac3

func isOpus*(buf: openArray[byte]): bool =
  ## Opus audio in an Ogg container: `OggS` page with `OpusHead` at offset 28.
  ## Must be checked before generic Ogg.
  return 35 < buf.len and
    buf[0] == 'O'.byte and buf[1] == 'g'.byte and
    buf[2] == 'g'.byte and buf[3] == 'S'.byte and
    buf[28] == 'O'.byte and buf[29] == 'p'.byte and
    buf[30] == 'u'.byte and buf[31] == 's'.byte and
    buf[32] == 'H'.byte and buf[33] == 'e'.byte and
    buf[34] == 'a'.byte and buf[35] == 'd'.byte
generateFileFunc Opus

func isDff*(buf: openArray[byte]): bool =
  ## DSDIFF: `FRM8` chunk with `DSD ` form type at offset 12.
  return 15 < buf.len and
    buf[0] == 'F'.byte and buf[1] == 'R'.byte and
    buf[2] == 'M'.byte and buf[3] == '8'.byte and
    buf[12] == 'D'.byte and buf[13] == 'S'.byte and
    buf[14] == 'D'.byte and buf[15] == ' '.byte
generateFileFunc Dff

const
  audioMatcher* = @[
    (typeMidi, isMidi),
    (typeOpus, isOpus),
    (typeOgg, isOgg),
    (typeFlac, isFlac),
    (typeWav, isWav),
    (typeAmr, isAmr),
    (typeMp3, isMp3),
    (typeAac, isAac),
    (typeM4a, isM4a),
    (typeAiff, isAiff),
    (typeDff, isDff),
    (typeApe, isApe),
    (typeVoc, isVoc),
    (typeAu, isAu),
    (typeWv, isWv),
    (typeAc3, isAc3),
  ]

