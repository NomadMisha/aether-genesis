'use strict';
const english = new URLSearchParams(location.search).get('lang')==='en';
if(english){
  document.documentElement.lang='en';
  document.querySelectorAll('[data-en]').forEach(node=>node.textContent=node.dataset.en);
  const lang=document.getElementById('lang');
  lang.textContent='Русский';
  lang.href='./';
  lang.hreflang='ru';
}
const samples = [...document.querySelectorAll('[data-tone]')].map(button=>{
  const sample=new Audio('media/cut'+button.dataset.tone+'.wav');
  sample.preload='none';
  sample.addEventListener('ended',()=>button.classList.remove('audible'));
  button.addEventListener('click',()=>{
    const notice=document.getElementById('soundMessage');
    document.querySelectorAll('video').forEach(video=>video.pause());
    notice.textContent='';
    button.classList.remove('audible');
    void button.offsetWidth;
    sample.currentTime=0;
    sample.play().then(()=>button.classList.add('audible')).catch(err=>{
      if(err.name!=='AbortError')notice.textContent=english?'Audio unavailable. Check your connection.':'Звук не загрузился. Проверьте соединение.';
    });
  });
  return {sample,button};
});
const recordings=[...document.querySelectorAll('video')];
recordings.forEach(video=>video.addEventListener('play',()=>{
  recordings.forEach(other=>{if(other!==video)other.pause()});
  samples.forEach(({sample,button})=>{sample.pause();button.classList.remove('audible')});
}));
const frames=['start','swipe','first'];
const captions=english?[
 '22 moves. Collect 14 drops, 16 rubies and 10 moons.',
 'Three drops are gone. Four more line up in the second row to form a comet.',
 '21 moves left. Seven more drops to collect. A horizontal comet has appeared in row two.'
]:[
 'В запасе 22 хода. Нужно собрать 14 капель, 16 рубинов и 10 лун.',
 'Три капли уже собраны. Ещё четыре во втором ряду складываются в комету.',
 'Остался 21 ход. Нужны ещё семь капель. Во втором ряду появилась горизонтальная комета.'
];
const steps=document.querySelectorAll('[data-step]');
function change(i){
  steps.forEach((b,j)=>b.setAttribute('aria-pressed',String(i===j)));
  document.getElementById('frame').src='media/'+frames[i]+'.png';
  document.getElementById('frame').alt=captions[i];
  document.getElementById('explain').textContent=captions[i];
}
steps.forEach((b,i)=>b.addEventListener('click',()=>change(i)));
change(0);
