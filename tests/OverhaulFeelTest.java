import processing.awt.PGraphicsJava2D;
import processing.core.PApplet;
import java.nio.file.*;

/**
 * Regressions for the game-feel overhaul: the held item over COLLECT, keyboard
 * skips, particle and sound contracts, and the rule that time-based effects
 * never leak into offscreen test renders. Never mutates saved progress.
 */
public class OverhaulFeelTest {
  static class TestSketch extends Catatoullie {
    @Override public void saveProgress(){}
    @Override public String progressPath(){return Paths.get("tmp/overhaul-feel/test-save.json").toAbsolutePath().toString();}
    @Override public processing.video.Movie createEndingMovie(String source){return null;}
    @Override public void updateKitchenMusic(){}
  }
  static Catatoullie app;
  static Path out=Paths.get("tmp/overhaul-feel");
  static int checks=0;
  static void check(boolean b,String m){checks++;if(!b)throw new AssertionError(m);}
  static void press(int x,int y){app.lastTick=app.millis();app.mouseX=x;app.mouseY=y;app.mouseButton=PApplet.LEFT;app.mousePressed();}
  static void move(int x,int y){app.mouseX=x;app.mouseY=y;app.mouseDragged();}
  static void release(int x,int y){app.lastTick=app.millis();app.mouseX=x;app.mouseY=y;app.mouseButton=PApplet.LEFT;app.mouseReleased();}
  static void paint(String name,Runnable draw){
    app.g.beginDraw();app.textFont(app.uiFont);app.imageMode(PApplet.CORNER);app.rectMode(PApplet.CORNER);app.textAlign(PApplet.CENTER,PApplet.CENTER);
    draw.run();app.g.endDraw();if(name!=null)app.g.save(out.resolve(name+".png").toString());
  }

  /** Audit finding 2: the held item used to stop at the bin wall while the pointer sat over COLLECT. */
  static void checkHeldOverCollect(){
    app.model.restoreProgress(31);app.beginMission(1);app.model.beginSearch();app.screen=app.GAME;app.paused=false;app.showHelp=false;app.lastTick=app.millis();
    while(!app.model.top().name.equals("All-Purpose Flour"))app.model.setAsideTop(app.model.top());
    GameModel.Item top=app.model.top();
    press(Math.round(app.pawX[0]),Math.round(app.pawY[0]));move(640,357);
    check(app.heldItem==top,"Paw grabs the pile top");
    move(1120,355);
    check(app.heldOverCollect(),"Dragging over COLLECT is recognised while the paw is held");
    check(app.heldPawX()>1050,"Held item follows the pointer over COLLECT instead of stopping at the bin wall: "+app.heldPawX());
    paint("held-over-collect",()->app.drawGame());
    release(1120,355);
    check(app.heldItem==top,"Wrong-order drop on COLLECT keeps the item in the paw");
    check(!app.heldOverCollect(),"Released paw is no longer treated as over COLLECT");
    check(app.pawX[0]<996,"Rejected item settles back inside the bin, never pinned over the bag: "+app.pawX[0]);
    app.mouseX=Math.round(app.heldPawX());app.mouseY=Math.round(app.heldPawY());
    check(app.pawHit(0),"Settled paw stays grabbable where it is drawn");
    // The bag's hit area is forgiving at its edges and exact outside them.
    check(app.overCollect(996,138)&&app.overCollect(1262,590)&&app.overCollect(1120,355),"COLLECT accepts drops across its whole card");
    check(!app.overCollect(990,355)&&!app.overCollect(1270,355)&&!app.overCollect(1120,600),"COLLECT ignores drops outside its card");
    app.resetPaws();
  }

  /** Round 2: the held item must follow the pointer anywhere on screen; the old clamps pinned it to the bin wall, which felt like a frozen mouse. */
  static void checkFreeDragOutsideCan(){
    app.model.restoreProgress(31);app.beginMission(1);app.model.beginSearch();app.screen=app.GAME;app.paused=false;app.showHelp=false;app.lastTick=app.millis();
    GameModel.Item top=app.model.top();
    press(Math.round(app.pawX[0]),Math.round(app.pawY[0]));move(640,357);
    check(app.heldItem==top,"Paw grabs the pile top for the free-drag check");
    move(120,705);
    check(Math.abs(app.heldPawX()-120)<30&&Math.abs(app.heldPawY()-705)<30,"Held item reaches the lower-left corner instead of stopping at the bin wall: "+app.heldPawX()+","+app.heldPawY());
    check(app.heldOutsideDropZones(),"Outside the can and COLLECT is reported as no drop zone");
    paint("held-outside-can",()->app.drawGame());
    move(1250,60);
    check(Math.abs(app.heldPawX()-1250)<30&&Math.abs(app.heldPawY()-60)<30,"Held item reaches the upper-right corner: "+app.heldPawX()+","+app.heldPawY());
    release(1250,60);
    check(app.heldItem==top&&app.heldPawX()<996&&app.heldPawY()<=640,"Item dropped outside settles back inside the bin: "+app.heldPawX()+","+app.heldPawY());
    app.resetPaws();
  }

  /** macOS reports the main Enter key as RETURN; it must skip like ENTER and SPACE. */
  static void checkKeyboardSkips(){
    char[] keys={PApplet.ENTER,PApplet.RETURN,' '};
    for(char k:keys){
      app.screen=app.CUTSCENE;app.introDestination=app.LEVEL_SELECT;app.key=k;app.keyCode=0;app.keyEvent=null;app.keyPressed();
      check(app.screen==app.LEVEL_SELECT,"Key code "+(int)k+" skips the intro cutscene");
    }
    app.screen=app.MENU;
  }

  /** Effects keep the documented particle contract and honour the effects slider. */
  static void checkParticles(){
    float saved=app.vfxAmount;
    app.particles.clear();app.vfxAmount=1;app.burst(200,200,12,app.GOLD);
    check(app.particles.size()==12,"Full effects spawn exactly the requested burst");
    app.particles.clear();app.vfxAmount=.5f;app.burst(200,200,12,app.GOLD);
    check(app.particles.size()==6,"Half effects spawn half the burst");
    app.particles.clear();app.vfxAmount=0;app.burst(200,200,12,app.GOLD);app.confetti(640,200,40,300);app.dustPuff(200,200,10);
    check(app.particles.isEmpty(),"Effects slider at zero spawns no particles");
    app.vfxAmount=1;for(int i=0;i<20;i++)app.burst(200,200,40,app.CREAM);
    check(app.particles.size()<=app.PARTICLE_CAP,"Particle count stays under the cap");
    app.particles.clear();app.vfxAmount=saved;
  }

  /** Shake, hitstop and springs never move offscreen test renders (frameCount is 0). */
  static void checkLiveOnlyFeel(){
    check(!app.liveFrame(),"Tests render offscreen frames");
    app.vfxAmount=1;app.addShake(1);app.updateFeel(16);
    check(!app.shaking(),"Screen shake never moves an offscreen render");
    Catatoullie.Spring spring=app.new Spring(1,520,22);spring.kick(5);
    check(spring.velocity==0,"Spring kicks are ignored outside live frames");
    spring.target=2;for(int i=0;i<200;i++)spring.update(.016f);
    check(Math.abs(spring.value-2)<.01f,"Springs settle on their target: "+spring.value);
    spring.snap(0);spring.target=1;spring.update(5);
    check(!Float.isNaN(spring.value)&&Math.abs(spring.value-1)<.05f,"A five-second hitch cannot make a spring explode: "+spring.value);
    app.hitstop(120);check(app.frozen(),"Hitstop freezes gameplay motion briefly");
    app.clearFeel();check(!app.frozen()&&app.shakeTrauma==0,"Leaving a level clears hitstop and shake");
    app.vfxAmount=0;app.hitstop(120);app.addShake(1);
    check(!app.frozen()&&app.shakeTrauma==0,"Effects slider at zero disables hitstop and shake");
    app.vfxAmount=1;
    app.floatText("Chicken",400,300,app.GOLD);app.ringPulse(400,300,40,app.GOLD);app.goMenu();
    check(app.floatTexts.isEmpty()&&app.ringPulses.isEmpty(),"Returning to the menu clears popups and rings");
  }

  /** Toast tone resets after each message so a later neutral message is not coloured. */
  static void checkToastTone(){
    app.nextToastTone=2;app.notifyPlayer("Chicken collected");
    check(app.toastTone==2&&app.nextToastTone==0,"A success toast carries the green tone once");
    app.notifyPlayer("Plain message");
    check(app.toastTone==0,"The next toast is neutral again");
    app.toastUntil=0;
  }

  /** Every synthesized effect is audible, bounded, finishes, and respects the effects volume. */
  static void checkSoundEffects(){
    int[] types={app.SFX_PICKUP,app.SFX_DROP,app.SFX_COLLECT,app.SFX_WRONG,app.SFX_THUD,app.SFX_STAR,app.SFX_TICK,app.SFX_WIN,app.SFX_POP,app.SFX_CHOMP};
    for(int type:types){
      Catatoullie.GentleAudio audio=app.new GentleAudio();audio.gain=0;audio.effectsGain=.7f;
      audio.trigger(type,3);long energy=0;int peak=0,length=audio.sfxLength(type);
      for(int i=0;i<length+400;i++){int s=audio.renderSample(i);energy+=Math.abs(s);peak=Math.max(peak,Math.abs(s));}
      check(energy>0,"Sound effect "+type+" is audible");
      check(peak<32767,"Sound effect "+type+" never clips: "+peak);
      long tail=0;for(int i=0;i<400;i++)tail+=Math.abs(audio.renderSample(length+400+i));
      check(tail==0,"Sound effect "+type+" ends and frees its voice");
      Catatoullie.GentleAudio muted=app.new GentleAudio();muted.gain=0;muted.effectsGain=0;muted.trigger(type,3);
      long mutedEnergy=0;for(int i=0;i<length;i++)mutedEnergy+=Math.abs(muted.renderSample(i));
      check(mutedEnergy==0,"Effects volume at zero silences sound effect "+type);
    }
  }

  /** The Level 3 pause card is light yellow, so its sensitivity label must use dark ink. */
  static void checkReadableSensitivity(){
    int[] dark=new int[2];
    for(int pass=0;pass<2;pass++){
      final int p=pass;
      paint(null,()->{app.background(0xffedcd5e);if(p==0)app.drawStageSensitivity(450,601);else app.drawStageSensitivity(450,601,app.INK);});
      app.g.loadPixels();
      for(int y=612;y<638;y++)for(int x=530;x<750;x++){int c=app.g.pixels[y*1280+x];if((c>>16&255)+(c>>8&255)+(c&255)<240)dark[pass]++;}
    }
    check(dark[1]>60&&dark[1]>dark[0]*3,"Dark sensitivity label is readable on the yellow card: "+dark[0]+" vs "+dark[1]);
  }

  /** Results screens draw their final state offscreen, with buttons where the input code expects them. */
  static void checkResultScreens(){
    app.model.restoreProgress(0);app.beginMission(0);app.model.beginSearch();app.screen=app.GAME;
    app.lastTick=app.millis();
    app.resetPaws();app.screen=app.TIME_UP;
    paint("time-up",()->app.drawTimeUp());
    press(640,407);check(app.screen==app.LOADING,"TIME'S UP retry button restarts the trash can");
    app.screen=app.CONGRATS;app.starsAnnounced=0;
    paint("congrats",()->app.drawCongrats());
    press(640,568);check(app.screen==app.MENU,"CONGRATS main menu button returns to the menu");
  }

  public static void main(String[] args)throws Exception{
    app=new TestSketch();Files.createDirectories(out);
    java.lang.reflect.Field path=PApplet.class.getDeclaredField("sketchPath");path.setAccessible(true);path.set(app,Paths.get("").toAbsolutePath().toString());
    app.width=1280;app.height=720;app.g=new PGraphicsJava2D();app.g.setParent(app);app.g.setPrimary(false);app.g.setSize(1280,720);
    app.g.beginDraw();app.uiFont=app.createFont("Arial",18,true);app.headingFont=app.createFont("Arial Bold",28,true);app.g.endDraw();
    app.loadAssets();app.g.beginDraw();app.initLanguages();app.g.endDraw();
    checkHeldOverCollect();checkFreeDragOutsideCan();checkKeyboardSkips();checkParticles();checkLiveOnlyFeel();checkToastTone();checkSoundEffects();checkReadableSensitivity();checkResultScreens();
    System.out.println("OverhaulFeelTest passed: "+checks+" checks; screenshots in "+out);
  }
}
