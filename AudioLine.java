import javax.sound.sampled.AudioFormat;
import javax.sound.sampled.LineUnavailableException;
import javax.sound.sampled.SourceDataLine;

final class AudioLine {
  private AudioLine() {}

  static void prepare(SourceDataLine line, AudioFormat format, int bufferSize) throws LineUnavailableException {
    line.open(format, bufferSize);
  }
}
