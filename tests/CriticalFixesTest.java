import processing.awt.PGraphicsJava2D;
import processing.core.PApplet;
import java.nio.file.*;

/** Regressions for the first overhaul pass. Never mutates saved progress. */
public class CriticalFixesTest {
  static class TestSketch extends Catatoullie {
    @Override public void saveProgress(){}
    @Override public String progressPath(){return Paths.get("tmp/critical-fixes/test-save.json").toAbsolutePath().toString();}
    @Override public processing.video.Movie createEndingMovie(String source){return null;}
    @Override public void updateKitchenMusic(){}
  }
  static Catatoullie app;
  static Path out=Paths.get("tmp/critical-fixes");
  static int checks=0;
  static void check(boolean b,String m){checks++;if(!b)throw new AssertionError(m);}
  static void press(int x,int y){app.lastTick=app.millis();app.mouseX=x;app.mouseY=y;app.mouseButton=PApplet.LEFT;app.mousePressed();}
  static void drag(int x,int y){app.mouseX=x;app.mouseY=y;app.mouseDragged();}
  static void release(int x,int y){app.lastTick=app.millis();app.mouseX=x;app.mouseY=y;app.mouseReleased();}
  static int[] avatarOver(int background,float yaw){
    app.avatarYaw=yaw;app.avatarTargetYaw=yaw;
    app.g.beginDraw();app.g.background(background);app.imageMode(PApplet.CORNER);app.noTint();
    app.catPreview(640,690,640);app.g.endDraw();app.g.loadPixels();return app.g.pixels.clone();
  }
  /** Share of cat pixels whose colour depends on what is behind the cat. */
  static float seeThrough(float yaw){
    int[] dark=avatarOver(0xff000000,yaw),light=avatarOver(0xffffffff,yaw);
    int cat=0,translucent=0;
    for(int i=0;i<dark.length;i++){
      boolean darkBg=(dark[i]&0xffffff)==0,lightBg=(light[i]&0xffffff)==0xffffff;
      if(darkBg&&lightBg)continue;
      // Black versus white behind the cat: an opaque pixel barely moves (tint
      // rounding), a half-transparent one moves by about 128 per channel.
      int difference=Math.max(Math.abs((dark[i]>>16&255)-(light[i]>>16&255)),Math.max(Math.abs((dark[i]>>8&255)-(light[i]>>8&255)),Math.abs((dark[i]&255)-(light[i]&255))));
      cat++;if(difference>40)translucent++;
    }
    return cat==0?1:translucent/(float)cat;
  }
  static void checkAvatarTurn(){
    app.screen=app.CUSTOMIZE;app.wardrobeTab=0;app.selectedHat=2;app.selectedAccessory=0;
    for(int coat=0;coat<5;coat++)for(int view=0;view<4;view++){
      app.selectedCat=coat;
      float half=seeThrough(view+.5f),quarter=seeThrough(view+.25f),late=seeThrough(view+.75f),still=seeThrough(view);
      check(still<.06f,"A resting pose is opaque (coat "+coat+", view "+view+"): "+still);
      check(half<.06f,"Mid-turn cat stays opaque (coat "+coat+", view "+view+"): "+half);
      check(quarter<.35f&&late<.35f,"Early and late turn keep the dominant pose opaque (coat "+coat+", view "+view+"): "+quarter+" / "+late);
    }
    app.selectedCat=0;app.avatarYaw=.5f;app.avatarTargetYaw=.5f;
    app.g.beginDraw();app.g.background(app.INK);app.catPreview(640,690,640);app.g.endDraw();app.g.save(out.resolve("avatar-mid-turn.png").toString());
    app.setAvatarView(0);
  }
  static void startDish(){
    for(int i=0;i<5;i++)app.model.completed[i]=true;
    app.cooking.tutorialSeen=true;app.startCooking(0);
  }
  static void checkStageLoadingExit(){
    startDish();
    check(app.screen==app.COOK_LOADING&&app.kitchenLoadingCanExit(),"The first load of a dish still offers LEVELS");
    press(100,679);release(100,679);
    check(app.screen==app.WORLD_SELECT,"LEVELS on a dish's first load opens world selection");
    startDish();app.advanceKitchenLoading(app.KITCHEN_LOADING_MS);
    check(app.screen==app.COOK_GAME,"Dish starts");
    app.cooking.dequeued.add("Finished stage");app.beginKitchenLoading(app.COOK_GAME);
    int timer=app.cooking.remainingMs;
    check(!app.kitchenLoadingCanExit(),"Stage transitions hide LEVELS");
    press(100,679);release(100,679);
    check(app.screen==app.COOK_LOADING&&app.cooking.dish==0&&app.cooking.remainingMs==timer,"A click where LEVELS was cannot abandon the dish");
    app.key=PApplet.ESC;app.keyCode=0;app.keyPressed();
    check(app.screen==app.COOK_LOADING,"Escape cannot abandon the dish during a stage transition");
    app.g.beginDraw();app.drawKitchenScreen();app.g.endDraw();app.g.save(out.resolve("stage-loading.png").toString());
    app.advanceKitchenLoading(app.KITCHEN_LOADING_MS);
    check(app.screen==app.COOK_GAME,"Stage transition still continues into the kitchen");
    app.cooking.dequeued.clear();
  }
  static void checkPlainClick(){
    startDish();app.advanceKitchenLoading(app.KITCHEN_LOADING_MS);
    check(app.cooking.action().source.equals("board"),"First action takes the board");
    app.openKitchenStorage(1);float[] card=app.kitchenStorageCard(0);
    int x=(int)(card[0]+card[2]/2),y=(int)(card[1]+card[3]/2);
    app.toast="";app.toastUntil=0;
    press(x,y);check(app.kitchenHeld.equals("board"),"Pressing a storage card picks the item up");
    release(x,y);
    check(app.kitchenHeld.isEmpty()&&app.toastUntil==0,"A click without a drag returns the item without an error");
    app.openKitchenStorage(1);press(x,y);drag(x+200,y-120);release(x+200,y-120);
    check(app.toastUntil>0&&app.toast.equals("Almost! Drop it on the gold outline."),"A real drag of the right item to the wrong place explains the mistake");
  }
  public static void main(String[] args)throws Exception{
    app=new TestSketch();Files.createDirectories(out);
    java.lang.reflect.Field path=PApplet.class.getDeclaredField("sketchPath");path.setAccessible(true);path.set(app,Paths.get("").toAbsolutePath().toString());
    app.width=1280;app.height=720;app.g=new PGraphicsJava2D();app.g.setParent(app);app.g.setPrimary(false);app.g.setSize(1280,720);
    app.g.beginDraw();app.uiFont=app.createFont("Arial",18,true);app.headingFont=app.createFont("Arial Bold",28,true);app.g.endDraw();
    app.loadAssets();app.g.beginDraw();app.initLanguages();app.g.endDraw();
    checkAvatarTurn();checkStageLoadingExit();checkPlainClick();
    System.out.println("CriticalFixesTest passed: "+checks+" checks; screenshots in "+out);
  }
}
