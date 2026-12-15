// Vector wordmark, expressed in the same two faces as the title screen.
// The little courier is the seal of the Ink Sea. No taglines or platform marks.
const chars=require('./glyphs.cjs');
const dimension=[1000,562.5];
const glyph=(c,x,y,sx,sy=sx)=>'<path transform="translate('+x+' '+y+') scale('+sx+' '+(-sy)+')" d="'+chars[c]+'"/>';
const title=glyph('烬',49,438,.516,.462)+glyph('月',446,438,.516,.462);
const flourishes='<path d="M91 491 216 484 232 491 216 499Z M909 491 784 484 768 491 784 499Z"/><path d="m232 491 9-6 9 6-9 6ZM768 491l-9-6-9 6 9 6Z"/>';
const seal=`
 <g transform="translate(839 46) rotate(3 49 50)">
  <path d="M1 3 33 1 38 3 96 1 99 30 97 49 99 59 99 97 70 99 57 98 42 100 5 99 2 73 1 43 3 37Z" fill="#f4d298" stroke="#7a211b" stroke-width="3"/>
  <path d="M6 7 27 5 45 6 91 5 95 23 94 50 95 79 92 94 76 95 70 93 37 95 7 94 5 58Z" fill="#af2d1f"/>
  <g fill="#ffedc4">
   <path d="M14 27Q30 25 46 36L30 15Q51 17 59 38L65 35Q70 28 77 34L88 38 75 40Q67 41 67 49C63 57 54 61 44 61L21 86 27 70 11 73 36 56Q25 54 15 43L34 46 11 34 32 39Z"/>
   <path d="M50 61 47 70 39 76 51 74 53 61ZM58 58 59 66 54 72 63 70 62 58ZM56 11l2.6 7.8L66 21l-7.4 2.6L56 31l-2.4-7.4L46 21l7.6-2.2Z"/>
   <path d="m68 53 21-3-1 3-22 3Zm-5 8 18-2-1 3-16 2ZM64 67l22-3-1 3-20 3ZM54 78l23-3-1 2-20 4Z"/>
  </g>
  <g fill="none" stroke="#a7261d" stroke-width="1.8" stroke-linecap="round">
   <path d="M31 26Q46 33 54 46M20 30Q42 35 50 50M37 45 46 51M34 57Q58 55 65 39M72 37l7 .5"/>
   <circle cx="71" cy="35.6" r="1.45" fill="#a7261d"/>
  </g>
 </g>`;
const compass=`
 <g fill="none" stroke="currentColor" transform="translate(0 6) scale(1 .938)">
  <circle cx="479" cy="236" r="222" stroke-dasharray="214 12 128 5 76 35 206 29 58 9 322 4 98 4 65 6 11 32" stroke-width="2.8"/>
  <path d="M264 312A229 229 0 0 1 651 81M706 195Q724 347 597 432M611 413Q643 389 667 353M351 39l-16 15" stroke-width="3.5"/>
  <path d="M286 97q23-40 106-72l-13 8q15-13 42-16Q345 39 286 97ZM693 178Q672 72 570 35Q659 65 690 155l-4-1Z" fill="currentColor" stroke="none"/>
  <path transform="translate(-21 -10)" d="M83 103q29-8 52 2 37-36 79-29-47 11-77 44-24-18-54-17Zm-4 31q20-5 38 6 18-21 40-20-23 9-38 27-13-9-40-13ZM130 47q19-5 34 3 22-23 45-18-23 3-44 26-12-8-35-11Z" fill="currentColor" stroke="none"/>
 </g>`;
function lettering({ivory=false,mini=false,width=1280,height=720}={}){
 const swatch=ivory?['#fff8dd','#ffedc9','#55361f','#1b2029','#f2bd64','#ffdf95']:['#10222e','#1f2d30','#e0c287','#fff0cf','#a87331','#78381e'];
 const [ink,inkLight,shade,rim,metal,sub]=swatch;
 const secondary=[...'墨海绘卷'].map((c,i)=>glyph(c,mini?231+i*142:257+i*130,mini?535:525,mini?.116:.095,mini?.105:.09)).join('');
 const silhouette=(contents,filled,extra='')=>'<g fill="'+filled+'" stroke="'+filled+'" stroke-width="'+(mini?'30':ivory?'20':'12')+'" paint-order="stroke fill" '+extra+'>'+contents+'</g>';
 const inky=(contents,filled,weight=2)=>'<g fill="'+filled+'" stroke="'+filled+'" stroke-width="'+weight+'" paint-order="stroke fill">'+contents+'</g>';
 return `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 1000 562.5" color="${metal}" stroke-linejoin="round" stroke-linecap="round">
  <defs><linearGradient id="di" x1="0" y1="0" x2=".22" y2="1"><stop stop-color="${ink}"/><stop offset="1" stop-color="${inkLight}"/></linearGradient></defs>
  ${mini?'':compass}
  <g transform="rotate(-5.6 469 240)">
   ${silhouette(title,shade,'transform="translate(3 5)"')}
   ${silhouette(title,rim)}
   ${inky(title,'url(#di)',mini?12:4)}
  </g>
  ${seal}
  <g transform="${mini?'translate(0 -2)':'translate(0 0)'}">
   <g stroke="${rim}" stroke-width="${ivory?88:62}" fill="${rim}">${secondary}</g>
   ${inky(secondary,sub,mini?29:17)}
   ${mini?'':'<g fill="'+metal+'">'+flourishes+'</g>'}
  </g>
 </svg>`
}
module.exports={lettering,dimension};
