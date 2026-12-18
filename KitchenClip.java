import javax.sound.sampled.AudioInputStream;
import javax.sound.sampled.Clip;
import javax.sound.sampled.LineUnavailableException;
import java.io.IOException;

final class KitchenClip {
  private KitchenClip() {}

  static void load(Clip clip, AudioInputStream stream) throws LineUnavailableException, IOException {
    clip.open(stream);
  }
}
