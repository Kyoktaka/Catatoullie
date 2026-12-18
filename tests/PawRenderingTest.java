import processing.core.*;
import processing.awt.PGraphicsJava2D;
import java.nio.file.*;
import java.util.*;

/** Coat caches, grip occlusion and real input checks without changing personal progress. */
public class PawRenderingTest {
 static class App extends Catatoullie {
  @Override public void saveProgress(){}
  @Override public void updateMusic(){}
  @Override public int millis(){return 60000;}
 }
 static App app;static int checks;static Path out=Paths.get("tmp/paw-fixes");
 static void check(boolean ok,String message){checks++;if(!ok)throw new AssertionError(message);}
 static void paint(String name,Runnable draw){app.g.beginDraw();app.textFont(app.uiFont);app.imageMode(PApplet.CORNER);app.rectMode(PApplet.CORNER);draw.run();app.g.endDraw();if(name!=null)app.g.save(out.resolve(name+".png").toString());}
 static void press(int x,int y){app.mouseX=x;app.mouseY=y;app.mouseButton=PApplet.LEFT;app.mousePressed();}
 static void move(int x,int y){app.mouseX=x;app.mouseY=y;app.mouseDragged();}
 static void release(int x,int y){app.mouseX=x;app.mouseY=y;app.mouseReleased();}
 static void pawTo(int x,int y){press(Math.round(app.pawX[0]),Math.round(app.pawY[0]));move(x,y);release(x,y);}
 static void coatImages(){
  for(int side=0;side<2;side++)for(int part=0;part<3;part++){
   app.selectedCat=0;PImage original=app.pawPart(side,part);check(original!=null,"Original paw part exists");original.loadPixels();
   for(int coat=1;coat<5;coat++){
    app.selectedCat=coat;PImage image=app.pawPart(side,part);image.loadPixels();boolean sameAlpha=true;int changed=0;
    for(int i=0;i<image.pixels.length;i++){if((image.pixels[i]>>>24)!=(original.pixels[i]>>>24))sameAlpha=false;if(image.pixels[i]!=original.pixels[i])changed++;}
    check(sameAlpha&&changed>100,"Coat changes fur while preserving original alpha and dimensions");
    check(image==app.pawPart(side,part),"Coat image is cached");
   }
   app.selectedCat=0;check(app.pawPart(side,part)==original,"Switching back restores original ginger art");
  }
 }
 static void grips(){
  app.model.restoreProgress(31);app.beginMission(1);app.model.beginSearch();app.screen=app.GAME;app.lastTick=app.millis();
  while(!app.model.top().name.equals("All-Purpose Flour"))app.model.setAsideTop(app.model.top());
  int pile=app.model.pile.size();GameModel.Item top=app.model.top();pawTo(640,357);
  check(app.heldItem==top&&app.model.pile.size()==pile,"Grab still takes only the logical stack top without removing it early");
  pawTo(820,280);check(app.heldItem==null&&app.model.pile.size()==pile-1,"Legal placement removes exactly one stack item");
  pawTo(820,280);check(app.heldItem==top,"Staged item remains retrievable");
  press(820,280);move(650,340);
  for(int coat=0;coat<5;coat++){
   app.selectedCat=coat;paint("level1-grip-coat-"+coat,()->app.drawGame());
   paint(null,()->{app.background(app.INK);app.ingredientArt(top,650,340,app.ITEM_SIZE);});app.g.loadPixels();int[] without=app.g.pixels.clone();
   paint(null,()->{app.background(app.INK);app.ingredientArt(top,650,340,app.ITEM_SIZE);app.drawHeldPaw(0,650,340,330,750,1,app.ingredientImage(top),app.ITEM_SIZE,app.ITEM_SIZE,true);});app.g.loadPixels();int covered=0,centre=0;
   for(int y=300;y<410;y++)for(int x=580;x<720;x++)if(without[y*1280+x]!=app.g.pixels[y*1280+x])covered++;
   for(int y=325;y<355;y++)for(int x=635;x<665;x++)if(without[y*1280+x]!=app.g.pixels[y*1280+x])centre++;
   check(covered>100,"Curled fingertips visibly hold the near edge of the item");
   check(centre==0,"The grip never cuts across the centre of the flour sack");
  }
  release(1120,355);check(app.heldItem==top,"Wrong-order collection keeps ownership");
  app.mouseX=Math.round(app.pawX[0]);app.mouseY=Math.round(app.pawY[0]);check(app.pawHit(0),"Rejected drop leaves visible grip and hitbox together");
  pawTo(299,146);check(app.heldItem==null&&app.placedOrder.contains(top),"Edge drop remains accepted with a grip");
  app.resetPaws();
 }
 static void fullscreenInput(){
  int[][] sizes={{1280,720},{1920,1080},{1366,768},{1920,1200},{1024,768},{2560,1080}};
  for(int[] size:sizes){
   app.width=size[0];app.height=size[1];float fit=app.gameViewportScale();
   int physicalX=Math.round((app.width-1280*fit)/2+1100*fit),physicalY=Math.round((app.height-720*fit)/2+549*fit);
   check(Math.abs(app.gamePointerX(physicalX)-1100)<=1&&Math.abs(app.gamePointerY(physicalY)-549)<=1,"Fullscreen pointer aligns at "+Arrays.toString(size));
   app.screen=app.MENU;app.paused=false;app.showHelp=false;app.focused=true;
   app.handleMouseEvent(new processing.event.MouseEvent(null,0,processing.event.MouseEvent.PRESS,0,physicalX,physicalY,PApplet.LEFT,1));
   check(app.screen==app.OPTIONS,"Scaled Options button remains clickable at "+Arrays.toString(size));
   app.updateKitchenSceneGeometry();check(app.kitchenGeometryWidth==1280&&app.kitchenGeometryHeight==720,"Kitchen artwork and hitboxes keep the same logical viewport");
  }
  app.width=1280;app.height=720;
 }
 static void otherLevels(){
  app.model.restoreProgress(31);app.cooking.restore(31);app.cooking.tutorialSeen=true;app.startCooking(0);app.advanceKitchenLoading(app.KITCHEN_LOADING_MS);
  app.mouseX=620;app.mouseY=460;app.grabKitchenObject("board");
  for(int coat=0;coat<5;coat++){app.selectedCat=coat;paint("level2-coat-"+coat,()->app.drawKitchenGame());}
  app.enterMeal();app.meal.begin();app.mealLists=false;
  app.mouseX=Math.round(app.mealSources[0][0]);app.mouseY=Math.round(app.mealSources[0][1]);app.mouseButton=PApplet.LEFT;app.mealMousePressed();
  check(app.mealHeld==MealModel.Dish.BURGER,"Level 3 still picks up an actual dish");
  app.mouseX=650;app.mouseY=440;int size=app.meal.size();
  for(int coat=0;coat<5;coat++){app.selectedCat=coat;paint("level3-coat-"+coat,()->app.drawLevel3Entry());check(app.meal.size()==size,"Drawing colored Level 3 grip never changes stack");}
 }
 public static void main(String[] args)throws Exception{
  Files.createDirectories(out);app=new App();var path=PApplet.class.getDeclaredField("sketchPath");path.setAccessible(true);path.set(app,Paths.get("").toAbsolutePath().toString());
  app.width=1280;app.height=720;app.g=new PGraphicsJava2D();app.g.setParent(app);app.g.setPrimary(false);app.g.setSize(1280,720);
  app.loadAssets();app.g.beginDraw();app.initLanguages();app.g.endDraw();coatImages();grips();otherLevels();fullscreenInput();
  System.out.println("PawRenderingTest passed: "+checks+" checks; screenshots in "+out);
 }
}
